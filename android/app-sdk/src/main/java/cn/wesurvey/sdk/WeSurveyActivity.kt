package cn.wesurvey.sdk

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.Window
import android.view.WindowInsets
import android.view.WindowManager
import android.webkit.CookieManager
import android.webkit.GeolocationPermissions
import android.webkit.MimeTypeMap
import android.webkit.PermissionRequest
import android.webkit.RenderProcessGoneDetail
import android.webkit.SslErrorHandler
import android.webkit.ValueCallback
import android.webkit.WebChromeClient
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.FrameLayout
import android.widget.ImageButton

/**
 * 透明承载页，使用独立 Activity 接收系统文件选择、视频全屏以及运行时权限回调。
 */
internal class WeSurveyActivity : Activity() {
    companion object {
        const val EXTRA_SESSION_ID = "cn.wesurvey.sdk.EXTRA_SESSION_ID"
        private const val REQUEST_FILE_CHOOSER = 1001
        private const val REQUEST_MEDIA_PERMISSIONS = 1002
        private const val REQUEST_LOCATION_PERMISSIONS = 1003
        private const val BACKDROP_DIM_COLOR = 0x66000000
    }

    private var session: WeSurveySession? = null
    private var rootLayout: FrameLayout? = null
    private var backdropView: View? = null
    private var sheetContainer: FrameLayout? = null
    private var fullscreenContainer: FrameLayout? = null
    private var webView: WebView? = null
    private var customView: View? = null
    private var customViewCallback: WebChromeClient.CustomViewCallback? = null

    private var pendingFileCallback: ValueCallback<Array<Uri>>? = null
    private var pendingPermissionRequest: PermissionRequest? = null
    private var pendingGeolocationOrigin: String? = null
    private var pendingGeolocationCallback: GeolocationPermissions.Callback? = null

    private var insetTop = 0
    private var insetBottom = 0
    private var insetLeft = 0
    private var insetRight = 0
    private var lastParentWidth = 0
    private var lastParentHeight = 0

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            overrideActivityTransition(OVERRIDE_TRANSITION_OPEN, 0, 0)
        }
        requestWindowFeature(Window.FEATURE_NO_TITLE)
        window.setBackgroundDrawable(ColorDrawable(Color.TRANSPARENT))
        window.addFlags(WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED)

        val currentSession = intent.getStringExtra(EXTRA_SESSION_ID)?.let { WeSurvey.findSession(it) }
        if (currentSession == null || !currentSession.isPresented) {
            finishWithoutTransition()
            return
        }
        session = currentSession
        currentSession.attach(this)

        val content = buildContent(currentSession)
        setContentView(content)
        content.setOnApplyWindowInsetsListener { _, insets ->
            updateInsets(insets)
            applySheetLayout(resources.configuration)
            insets
        }
        content.addOnLayoutChangeListener { _, left, top, right, bottom, _, _, _, _ ->
            val width = right - left
            val height = bottom - top
            if (width != lastParentWidth || height != lastParentHeight) {
                lastParentWidth = width
                lastParentHeight = height
                applySheetLayout(resources.configuration)
            }
        }
        applySheetLayout(resources.configuration)
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        applySheetLayout(newConfig)
    }

    override fun onResume() {
        super.onResume()
        webView?.onResume()
    }

    override fun onPause() {
        webView?.onPause()
        super.onPause()
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        if (customView != null) {
            hideCustomView()
            return
        }
        session?.dismiss("user") ?: finishWithoutTransition()
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQUEST_FILE_CHOOSER) {
            return
        }
        val callback = pendingFileCallback ?: return
        pendingFileCallback = null
        if (resultCode != RESULT_OK || data == null) {
            callback.onReceiveValue(null)
            return
        }
        val uris = extractResultUris(data)
        callback.onReceiveValue(if (uris.isEmpty()) null else uris)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        when (requestCode) {
            REQUEST_MEDIA_PERMISSIONS -> handleMediaPermissionResult()
            REQUEST_LOCATION_PERMISSIONS -> handleLocationPermissionResult()
        }
    }

    override fun onDestroy() {
        cancelPendingFileChooser()
        pendingPermissionRequest?.deny()
        pendingPermissionRequest = null
        pendingGeolocationCallback?.invoke(pendingGeolocationOrigin, false, false)
        pendingGeolocationOrigin = null
        pendingGeolocationCallback = null
        hideCustomView()

        webView?.let { wv ->
            wv.stopLoading()
            (wv.parent as? ViewGroup)?.removeView(wv)
            wv.destroy()
        }
        webView = null

        val closing = session
        session = null
        if (isFinishing) {
            closing?.dismiss("user")
        } else {
            closing?.detach(this)
        }
        super.onDestroy()
    }

    internal fun finishWithoutTransition() {
        if (isFinishing) {
            return
        }
        finish()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            overrideActivityTransition(OVERRIDE_TRANSITION_CLOSE, 0, 0)
        } else {
            @Suppress("DEPRECATION")
            overridePendingTransition(0, 0)
        }
    }

    @SuppressLint("SetJavaScriptEnabled")
    private fun buildContent(currentSession: WeSurveySession): ViewGroup {
        val configuration = currentSession.configuration
        val isFullScreen = configuration.presentationMode == WeSurveyPresentationMode.FullScreen

        val root = FrameLayout(this)
        rootLayout = root

        val backdrop = View(this)
        backdrop.setBackgroundColor(if (isFullScreen) Color.TRANSPARENT else BACKDROP_DIM_COLOR)
        if (!isFullScreen && configuration.dismissOnBackdrop) {
            backdrop.setOnClickListener { currentSession.dismiss("user") }
        }
        backdropView = backdrop
        root.addView(
            backdrop,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            ),
        )

        val sheet = FrameLayout(this)
        sheet.setBackgroundColor(Color.WHITE)
        // 阻止点击问卷容器内的空白区域透传到遮罩关闭弹窗。
        sheet.setOnClickListener { }
        sheetContainer = sheet
        root.addView(sheet)

        val webView = WebView(this)
        this.webView = webView
        webView.settings.javaScriptEnabled = true
        webView.settings.domStorageEnabled = true
        webView.settings.allowFileAccess = false
        webView.settings.allowContentAccess = false
        webView.settings.mediaPlaybackRequiresUserGesture = false
        CookieManager.getInstance().setAcceptCookie(true)
        CookieManager.getInstance().setAcceptThirdPartyCookies(webView, true)
        webView.settings.userAgentString =
            webView.settings.userAgentString + " " + WeSurveyUrl.USER_AGENT_PRODUCT
        webView.addJavascriptInterface(WeSurveyBridge(currentSession), "WeSurvey")
        webView.webViewClient = createWebViewClient(currentSession)
        webView.webChromeClient = createWebChromeClient(currentSession)
        sheet.addView(
            webView,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            ),
        )

        val close = ImageButton(this)
        close.setImageResource(android.R.drawable.ic_menu_close_clear_cancel)
        close.contentDescription = "Close"
        close.setBackgroundColor(Color.TRANSPARENT)
        val minSize = (48 * resources.displayMetrics.density).toInt()
        val closeLp = FrameLayout.LayoutParams(minSize, minSize)
        closeLp.gravity = Gravity.END or Gravity.TOP
        close.setOnClickListener { currentSession.dismiss("user") }
        sheet.addView(close, closeLp)

        val fullscreen = FrameLayout(this)
        fullscreen.setBackgroundColor(Color.BLACK)
        fullscreen.visibility = View.GONE
        fullscreenContainer = fullscreen
        root.addView(
            fullscreen,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            ),
        )

        webView.loadUrl(currentSession.surveyUrl)
        return root
    }

    private fun createWebViewClient(currentSession: WeSurveySession): WebViewClient {
        return object : WebViewClient() {
            @Deprecated("Deprecated in Java")
            override fun shouldOverrideUrlLoading(view: WebView, url: String): Boolean {
                return blockIfNeeded(currentSession, url, true)
            }

            override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean {
                return blockIfNeeded(currentSession, request.url.toString(), request.isForMainFrame)
            }

            @Deprecated("Deprecated in Java")
            override fun onReceivedError(
                view: WebView,
                errorCode: Int,
                description: String?,
                failingUrl: String?,
            ) {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M &&
                    (failingUrl == null || failingUrl == view.url)
                ) {
                    currentSession.emit(
                        WeSurveyEvent(
                            "failed",
                            mapOf(
                                "code" to WeSurveyException.LOAD_FAILED,
                                "message" to (description ?: "load_failed"),
                            ),
                        ),
                    )
                }
            }

            override fun onReceivedError(
                view: WebView,
                request: WebResourceRequest,
                error: WebResourceError,
            ) {
                if (request.isForMainFrame) {
                    currentSession.emit(
                        WeSurveyEvent(
                            "failed",
                            mapOf(
                                "code" to WeSurveyException.LOAD_FAILED,
                                "message" to error.description.toString(),
                            ),
                        ),
                    )
                }
            }

            override fun onReceivedHttpError(
                view: WebView,
                request: WebResourceRequest,
                errorResponse: WebResourceResponse,
            ) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
                    request.isForMainFrame &&
                    errorResponse.statusCode >= 400
                ) {
                    currentSession.emit(
                        WeSurveyEvent(
                            "failed",
                            mapOf(
                                "code" to WeSurveyException.LOAD_FAILED,
                                "message" to "http_${errorResponse.statusCode}",
                            ),
                        ),
                    )
                }
            }

            override fun onRenderProcessGone(
                view: WebView,
                detail: RenderProcessGoneDetail,
            ): Boolean {
                val message = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && detail.didCrash()) {
                    "render_process_crashed"
                } else {
                    "render_process_killed"
                }
                currentSession.emit(
                    WeSurveyEvent(
                        "failed",
                        mapOf("code" to WeSurveyException.LOAD_FAILED, "message" to message),
                    ),
                )
                currentSession.dismiss("error")
                return true
            }

            override fun onReceivedSslError(
                view: WebView,
                handler: SslErrorHandler,
                error: android.net.http.SslError,
            ) {
                handler.cancel()
                currentSession.emit(
                    WeSurveyEvent(
                        "failed",
                        mapOf("code" to WeSurveyException.LOAD_FAILED, "message" to "ssl_error"),
                    ),
                )
            }
        }
    }

    private fun blockIfNeeded(
        currentSession: WeSurveySession,
        url: String,
        isMainFrame: Boolean,
    ): Boolean {
        val blocked = currentSession.allowlist.errorIfBlocked(url) ?: return false
        if (isMainFrame) {
            currentSession.emit(
                WeSurveyEvent(
                    "failed",
                    mapOf("code" to blocked.code, "message" to (blocked.message ?: blocked.code)),
                ),
            )
        }
        return true
    }

    private fun createWebChromeClient(currentSession: WeSurveySession): WebChromeClient {
        return object : WebChromeClient() {
            override fun getDefaultVideoPoster(): Bitmap {
                return Bitmap.createBitmap(1, 1, Bitmap.Config.ARGB_8888)
            }

            override fun onShowCustomView(view: View?, callback: CustomViewCallback?) {
                if (view == null) {
                    callback?.onCustomViewHidden()
                    return
                }
                if (customView != null) {
                    callback?.onCustomViewHidden()
                    return
                }
                customView = view
                customViewCallback = callback
                sheetContainer?.visibility = View.GONE
                fullscreenContainer?.apply {
                    addView(
                        view,
                        FrameLayout.LayoutParams(
                            ViewGroup.LayoutParams.MATCH_PARENT,
                            ViewGroup.LayoutParams.MATCH_PARENT,
                        ),
                    )
                    visibility = View.VISIBLE
                }
            }

            override fun onHideCustomView() {
                hideCustomView()
            }

            override fun onShowFileChooser(
                webView: WebView?,
                filePathCallback: ValueCallback<Array<Uri>>?,
                fileChooserParams: FileChooserParams?,
            ): Boolean {
                if (filePathCallback == null) {
                    return false
                }
                cancelPendingFileChooser()
                pendingFileCallback = filePathCallback

                val allowMultiple = fileChooserParams?.mode == FileChooserParams.MODE_OPEN_MULTIPLE
                val mimeTypes = resolveMimeTypes(fileChooserParams?.acceptTypes)
                val contentIntent = Intent(Intent.ACTION_GET_CONTENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    putExtra(Intent.EXTRA_ALLOW_MULTIPLE, allowMultiple)
                    when {
                        mimeTypes.isEmpty() -> type = "*/*"
                        mimeTypes.size == 1 -> type = mimeTypes[0]
                        else -> {
                            type = "*/*"
                            putExtra(Intent.EXTRA_MIME_TYPES, mimeTypes.toTypedArray())
                        }
                    }
                }
                val chooserTitle = fileChooserParams?.title?.takeIf { it.isNotBlank() }
                val chooser = Intent.createChooser(contentIntent, chooserTitle)
                return try {
                    @Suppress("DEPRECATION")
                    startActivityForResult(chooser, REQUEST_FILE_CHOOSER)
                    true
                } catch (_: ActivityNotFoundException) {
                    cancelPendingFileChooser()
                    true
                } catch (_: SecurityException) {
                    cancelPendingFileChooser()
                    true
                }
            }

            override fun onPermissionRequest(request: PermissionRequest?) {
                if (request == null) {
                    return
                }
                val origin = request.origin?.toString()
                if (origin == null || currentSession.allowlist.errorIfOriginBlocked(origin) != null) {
                    request.deny()
                    return
                }
                val requested = request.resources ?: emptyArray()
                val androidPermissions = mutableListOf<String>()
                for (resource in requested) {
                    when (resource) {
                        PermissionRequest.RESOURCE_VIDEO_CAPTURE -> androidPermissions.add(Manifest.permission.CAMERA)
                        PermissionRequest.RESOURCE_AUDIO_CAPTURE -> androidPermissions.add(Manifest.permission.RECORD_AUDIO)
                    }
                }
                if (androidPermissions.isEmpty()) {
                    request.deny()
                    return
                }
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
                    grantSupportedResources(request)
                    return
                }
                val missing = androidPermissions.filter {
                    checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED
                }
                if (missing.isEmpty()) {
                    grantSupportedResources(request)
                    return
                }
                val declarable = missing.filter { isPermissionDeclaredInManifest(it) }
                if (declarable.isEmpty()) {
                    grantSupportedResources(request)
                    return
                }
                pendingPermissionRequest?.deny()
                pendingPermissionRequest = request
                requestPermissions(declarable.toTypedArray(), REQUEST_MEDIA_PERMISSIONS)
            }

            override fun onGeolocationPermissionsShowPrompt(
                origin: String?,
                callback: GeolocationPermissions.Callback?,
            ) {
                if (origin == null || callback == null) {
                    return
                }
                if (currentSession.allowlist.errorIfOriginBlocked(origin) != null) {
                    callback.invoke(origin, false, false)
                    return
                }
                val fineGranted = hasPermission(Manifest.permission.ACCESS_FINE_LOCATION)
                val coarseGranted = hasPermission(Manifest.permission.ACCESS_COARSE_LOCATION)
                if (fineGranted || coarseGranted) {
                    callback.invoke(origin, true, false)
                    return
                }
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
                    callback.invoke(origin, false, false)
                    return
                }
                val toRequest = listOf(
                    Manifest.permission.ACCESS_FINE_LOCATION,
                    Manifest.permission.ACCESS_COARSE_LOCATION,
                ).filter { isPermissionDeclaredInManifest(it) }
                if (toRequest.isEmpty()) {
                    callback.invoke(origin, false, false)
                    return
                }
                pendingGeolocationCallback?.invoke(pendingGeolocationOrigin, false, false)
                pendingGeolocationOrigin = origin
                pendingGeolocationCallback = callback
                requestPermissions(toRequest.toTypedArray(), REQUEST_LOCATION_PERMISSIONS)
            }
        }
    }

    private fun hideCustomView() {
        val view = customView ?: return
        customView = null
        fullscreenContainer?.apply {
            removeView(view)
            visibility = View.GONE
        }
        sheetContainer?.visibility = View.VISIBLE
        val callback = customViewCallback
        customViewCallback = null
        callback?.onCustomViewHidden()
    }

    private fun cancelPendingFileChooser() {
        val callback = pendingFileCallback ?: return
        pendingFileCallback = null
        callback.onReceiveValue(null)
    }

    private fun handleMediaPermissionResult() {
        val request = pendingPermissionRequest ?: return
        pendingPermissionRequest = null
        grantSupportedResources(request)
    }

    private fun grantSupportedResources(request: PermissionRequest) {
        val granted = mutableListOf<String>()
        for (resource in request.resources ?: emptyArray()) {
            when (resource) {
                PermissionRequest.RESOURCE_VIDEO_CAPTURE -> {
                    if (hasPermission(Manifest.permission.CAMERA)) {
                        granted.add(resource)
                    }
                }
                PermissionRequest.RESOURCE_AUDIO_CAPTURE -> {
                    if (hasPermission(Manifest.permission.RECORD_AUDIO)) {
                        granted.add(resource)
                    }
                }
            }
        }
        if (granted.isEmpty()) {
            request.deny()
        } else {
            request.grant(granted.toTypedArray())
        }
    }

    private fun handleLocationPermissionResult() {
        val callback = pendingGeolocationCallback ?: return
        val origin = pendingGeolocationOrigin
        pendingGeolocationCallback = null
        pendingGeolocationOrigin = null
        val allowed = hasPermission(Manifest.permission.ACCESS_FINE_LOCATION) ||
            hasPermission(Manifest.permission.ACCESS_COARSE_LOCATION)
        callback.invoke(origin, allowed, false)
    }

    private fun hasPermission(permission: String): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED
        } else {
            packageManager.checkPermission(permission, packageName) == PackageManager.PERMISSION_GRANTED
        }
    }

    private fun isPermissionDeclaredInManifest(permission: String): Boolean {
        return try {
            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(
                    packageName,
                    PackageManager.PackageInfoFlags.of(PackageManager.GET_PERMISSIONS.toLong()),
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(packageName, PackageManager.GET_PERMISSIONS)
            }
            info.requestedPermissions?.contains(permission) == true
        } catch (_: Exception) {
            false
        }
    }

    private fun extractResultUris(data: Intent): Array<Uri> {
        val clip = data.clipData
        if (clip != null && clip.itemCount > 0) {
            val result = mutableListOf<Uri>()
            for (i in 0 until clip.itemCount) {
                clip.getItemAt(i)?.uri?.let { result.add(it) }
            }
            return result.toTypedArray()
        }
        val single = data.data ?: return emptyArray()
        return arrayOf(single)
    }

    private fun resolveMimeTypes(acceptTypes: Array<String>?): List<String> {
        if (acceptTypes.isNullOrEmpty()) {
            return emptyList()
        }
        val mimeMap = MimeTypeMap.getSingleton()
        val result = linkedSetOf<String>()
        for (raw in acceptTypes) {
            for (token in raw.split(",")) {
                val trimmed = token.trim()
                if (trimmed.isEmpty()) {
                    continue
                }
                if (trimmed.startsWith(".")) {
                    val ext = trimmed.substring(1).lowercase()
                    mimeMap.getMimeTypeFromExtension(ext)?.let { result.add(it) }
                } else if (trimmed.contains("/")) {
                    result.add(trimmed)
                }
            }
        }
        return result.toList()
    }

    private fun updateInsets(insets: WindowInsets) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val bars = insets.getInsets(
                WindowInsets.Type.systemBars() or
                    WindowInsets.Type.ime() or
                    WindowInsets.Type.displayCutout(),
            )
            insetTop = bars.top
            insetBottom = bars.bottom
            insetLeft = bars.left
            insetRight = bars.right
        } else {
            @Suppress("DEPRECATION")
            insetTop = insets.systemWindowInsetTop
            @Suppress("DEPRECATION")
            insetBottom = insets.systemWindowInsetBottom
            @Suppress("DEPRECATION")
            insetLeft = insets.systemWindowInsetLeft
            @Suppress("DEPRECATION")
            insetRight = insets.systemWindowInsetRight
        }
    }

    private fun applySheetLayout(config: Configuration) {
        val sheet = sheetContainer ?: return
        val currentSession = session ?: return
        val configuration = currentSession.configuration
        val metrics = resources.displayMetrics
        val parentWidth = if (lastParentWidth > 0) lastParentWidth else metrics.widthPixels
        val parentHeight = if (lastParentHeight > 0) lastParentHeight else metrics.heightPixels
        val lp = FrameLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT,
            ViewGroup.LayoutParams.MATCH_PARENT,
        )
        if (configuration.presentationMode == WeSurveyPresentationMode.FullScreen) {
            lp.width = ViewGroup.LayoutParams.MATCH_PARENT
            lp.height = ViewGroup.LayoutParams.MATCH_PARENT
            lp.gravity = Gravity.FILL
            sheet.setPadding(insetLeft, insetTop, insetRight, insetBottom)
        } else if (config.orientation == Configuration.ORIENTATION_LANDSCAPE) {
            lp.width = (parentWidth * configuration.clampedLandscapeFraction).toInt()
            lp.height = ViewGroup.LayoutParams.MATCH_PARENT
            lp.gravity = Gravity.END
            sheet.setPadding(0, insetTop, insetRight, insetBottom)
        } else {
            val desiredHeight = (parentHeight * configuration.clampedPortraitFraction).toInt()
            val availableHeight = (parentHeight - insetTop - insetBottom).coerceAtLeast(0)
            lp.width = ViewGroup.LayoutParams.MATCH_PARENT
            lp.height = if (availableHeight > 0) desiredHeight.coerceAtMost(availableHeight) else desiredHeight
            lp.gravity = Gravity.BOTTOM
            lp.bottomMargin = insetBottom
            sheet.setPadding(insetLeft, 0, insetRight, 0)
        }
        sheet.layoutParams = lp
    }
}
