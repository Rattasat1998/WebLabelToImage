package com.web.lb.to.img.web_label_to_image

import android.annotation.SuppressLint
import android.app.Activity
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.View
import android.webkit.WebView
import android.webkit.WebViewClient
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import java.io.ByteArrayOutputStream
import kotlin.math.absoluteValue
import kotlin.math.roundToInt

/** WebLabelToImagePlugin */
class WebLabelToImagePlugin :
  FlutterPlugin,
  MethodChannel.MethodCallHandler,
  ActivityAware {

  private lateinit var channel: MethodChannel
  private var appContext: Context? = null
  private var activity: Activity? = null

  override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    appContext = binding.applicationContext
    channel = MethodChannel(binding.binaryMessenger, "web_label_to_image")
    channel.setMethodCallHandler(this)
  }

  override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    channel.setMethodCallHandler(null)
    appContext = null
  }

  override fun onAttachedToActivity(binding: ActivityPluginBinding) {
    activity = binding.activity
  }

  override fun onDetachedFromActivityForConfigChanges() {
    activity = null
  }

  override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
    activity = binding.activity
  }

  override fun onDetachedFromActivity() {
    activity = null
  }

  override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
    when (call.method) {
      "contentToImage" -> contentToImage(call, result)
      else -> result.notImplemented()
    }
  }

  // -------------------------
  // Helpers
  // -------------------------

  private fun Bitmap.toByteArrayPng(): ByteArray {
    val baos = ByteArrayOutputStream()
    compress(Bitmap.CompressFormat.PNG, 100, baos)
    return baos.toByteArray()
  }

  /**
   * Create bitmap from WebView with a stable layout:
   * - lock measure width = offsetWidth (EXACTLY)
   * - layout height = finalHeight
   * - then draw
   *
   * Improvements for thermal:
   * - force white background
   * - draw with scale on canvas
   */
  private fun WebView.toBitmapStable(offsetWidth: Int, finalHeight: Int, scaleOverride: Double? = null): Bitmap? {
    if (offsetWidth <= 0 || finalHeight <= 0) return null

    val scaleFactor = (scaleOverride ?: this.scale.toDouble()).takeIf { it > 0 } ?: 1.0

    val wSpec = View.MeasureSpec.makeMeasureSpec(offsetWidth, View.MeasureSpec.EXACTLY)
    val hSpec = View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED)
    this.measure(wSpec, hSpec)
    this.layout(0, 0, offsetWidth, finalHeight)

    val outW = (offsetWidth * scaleFactor).absoluteValue.toInt().coerceAtLeast(1)
    val outH = (finalHeight * scaleFactor).absoluteValue.toInt().coerceAtLeast(1)

    val bitmap = Bitmap.createBitmap(outW, outH, Bitmap.Config.ARGB_8888)
    val canvas = Canvas(bitmap)
    canvas.drawColor(Color.WHITE)
    if (scaleFactor != 1.0) canvas.scale(scaleFactor.toFloat(), scaleFactor.toFloat())
    this.draw(canvas)

    return bitmap
  }

  private fun cleanup(webView: WebView) {
    try {
      webView.stopLoading()
      webView.loadUrl("about:blank")
      webView.destroy()
    } catch (_: Exception) {}
  }

  private fun resolveSafeHorizontalInsetsPx(activity: Activity): Pair<Int, Int> {
    val insets = activity.window.decorView.rootWindowInsets ?: return 0 to 0
    var left = 0
    var right = 0
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
      val cutout = insets.displayCutout
      if (cutout != null) {
        left = maxOf(left, cutout.safeInsetLeft)
        right = maxOf(right, cutout.safeInsetRight)
      }
    }
    return left to right
  }

  // -------------------------
  // Main method
  // -------------------------

  @SuppressLint("SetJavaScriptEnabled")
  private fun contentToImage(call: MethodCall, result: MethodChannel.Result) {
    val act = activity ?: run {
      result.error("NO_ACTIVITY", "Plugin requires an Activity.", null)
      return
    }

    val args = call.arguments as? Map<*, *> ?: emptyMap<String, Any>()
    var content = args["content"] as? String ?: ""

    val isHtml2bitmap = args["is_html2bitmap"] as? Boolean ?: false
    val durationMs = (args["duration"] as? Number)?.toLong() ?: 2000L
    val scaleArg = (args["scale"] as? Number)?.toDouble() ?: 1.0
    val widthArg = (args["width"] as? Number)?.toDouble()
    val heightArg = (args["height"] as? Number)?.toDouble()

    if (isHtml2bitmap) {
      result.error("UNSUPPORTED", "is_html2bitmap=true requires Html2Bitmap dependency. Use WebView capture instead.", null)
      return
    }

    val dwidth = act.window.windowManager.defaultDisplay.width
    val dheight = act.window.windowManager.defaultDisplay.height

    val layoutWidth = widthArg?.takeIf { it > 0 }?.toInt() ?: dwidth
    val layoutHeight = heightArg?.takeIf { it > 0 }?.toInt() ?: dheight

    val edgePadding = (args["edge_padding"] as? Number)?.toInt()
    val edgePaddingLeft = (args["edge_padding_left"] as? Number)?.toInt()
    val edgePaddingRight = (args["edge_padding_right"] as? Number)?.toInt()
    val useSafeInsets = (args["use_safe_insets"] as? Boolean) ?: true

    val (rawSafeLeft, rawSafeRight) = if (useSafeInsets) resolveSafeHorizontalInsetsPx(act) else 0 to 0
    val widthScale = if (dwidth > 0) layoutWidth.toFloat() / dwidth.toFloat() else 1f
    val safeLeft = (rawSafeLeft * widthScale).roundToInt().coerceAtLeast(0)
    val safeRight = (rawSafeRight * widthScale).roundToInt().coerceAtLeast(0)

    val paddingLeft = (edgePaddingLeft ?: edgePadding ?: safeLeft).coerceAtLeast(0)
    val paddingRight = (edgePaddingRight ?: edgePadding ?: safeRight).coerceAtLeast(0)

    // inject viewport + fixed width
    if (widthArg != null && widthArg > 0) {
      val widthInt = widthArg.toInt()
      val paddingCss = if (paddingLeft > 0 || paddingRight > 0) {
        "padding-left:${paddingLeft}px;padding-right:${paddingRight}px;"
      } else {
        "padding:0;"
      }
      val viewportMeta =
        "<meta name=\"viewport\" content=\"width=$widthInt, initial-scale=1.0, maximum-scale=1.0, user-scalable=no\"/>"
      val widthStyle =
        "<style>html,body{width:${widthInt}px !important;margin:0;${paddingCss}}*{box-sizing:border-box;}</style>"
      val injection = viewportMeta + widthStyle

      content = content.replaceFirst(Regex("(?i)<meta[^>]+name=[\"']viewport[\"'][^>]*>"), "")
      val headRegex = Regex("(?i)<head[^>]*>")
      content = if (headRegex.containsMatchIn(content)) {
        val headTag = headRegex.find(content)!!.value
        content.replaceFirst(headTag, "$headTag$injection")
      } else {
        injection + content
      }
    }

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
      WebView.enableSlowWholeDocumentDraw()
    }

    val webView = WebView(act)
    webView.layout(0, 0, layoutWidth, layoutHeight)

    webView.settings.javaScriptEnabled = true
    webView.settings.domStorageEnabled = true
    webView.settings.useWideViewPort = true
    webView.settings.javaScriptCanOpenWindowsAutomatically = true
    webView.settings.loadWithOverviewMode = true

    if (widthArg != null && widthArg > 0) {
      webView.settings.loadWithOverviewMode = false
      webView.settings.textZoom = 100
    }

    webView.loadDataWithBaseURL(null, content, "text/html", "UTF-8", null)
    webView.setInitialScale(100)

    webView.webViewClient = object : WebViewClient() {
      override fun onPageFinished(view: WebView, url: String) {
        super.onPageFinished(view, url)

        Handler(Looper.getMainLooper()).postDelayed({

          val widthOverride = widthArg?.takeIf { it > 0 }?.toInt()
          val js = if (widthOverride != null) {
            "(function(){var w=$widthOverride;document.body.style.width=w+'px';document.documentElement.style.width=w+'px';var h=Math.max(document.body.scrollHeight,document.documentElement.scrollHeight,document.body.offsetHeight,document.documentElement.offsetHeight);return [w,h];})();"
          } else {
            "(function(){var w=(document.body.offsetWidth||document.documentElement.offsetWidth||$layoutWidth);var h=Math.max(document.body.scrollHeight,document.documentElement.scrollHeight,document.body.offsetHeight,document.documentElement.offsetHeight);return [w,h];})();"
          }

          webView.evaluateJavascript(js) { ret ->
            try {
              val xy = JSONArray(ret)
              val offsetWidth = xy[0].toString().toDouble().toInt().coerceAtLeast(1)
              val jsHeight = xy[1].toString().toDouble().toInt().coerceAtLeast(1)

              val wSpec = View.MeasureSpec.makeMeasureSpec(offsetWidth, View.MeasureSpec.EXACTLY)
              val hSpec = View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED)
              webView.measure(wSpec, hSpec)
              val measuredH = webView.measuredHeight.coerceAtLeast(1)

              var finalH = maxOf(measuredH, jsHeight)
              if (finalH < 1000) finalH += 20

              val bmp = webView.toBitmapStable(offsetWidth, finalH, scaleArg)
              if (bmp != null) {
                result.success(bmp.toByteArrayPng())
              } else {
                result.error("CAPTURE_NULL", "Bitmap is null", null)
              }
            } catch (e: Exception) {
              result.error("CAPTURE_ERR", e.toString(), null)
            } finally {
              cleanup(webView)
            }
          }

        }, durationMs)
      }
    }
  }
}
