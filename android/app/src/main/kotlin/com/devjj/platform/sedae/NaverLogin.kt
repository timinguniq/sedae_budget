package com.devjj.platform.sedae

import android.app.Activity
import android.os.Handler
import android.os.Looper
import com.navercorp.nid.NidOAuth
import com.navercorp.nid.core.data.datastore.NidOAuthInitializingCallback
import com.navercorp.nid.core.data.errorcode.NidOAuthErrorCode
import com.navercorp.nid.oauth.domain.enum.NidOAuthLoginState
import com.navercorp.nid.oauth.util.NidOAuthCallback
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * 네이버 공식 SDK로 로그인해 refresh token을 준다. Dart의 `NaverLogin`이 부른다.
 * 사용자가 그만두면 null로, 실패하면 오류로 답한다.
 */
class NaverLogin(private val activity: Activity) : MethodChannel.MethodCallHandler {
    fun listen(messenger: BinaryMessenger) =
        MethodChannel(messenger, "sedae_budget/naver_login").setMethodCallHandler(this)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "signIn") return result.notImplemented()
        val (id, secret, name) =
            listOf("clientId", "clientSecret", "appName").map { call.argument<String>(it)!! }
        NidOAuth.setLogEnabled(false)
        // 준비가 끝나기 전에 로그인을 부르면 SDK는 아무 답도 하지 않는다.
        val ready =
            object : NidOAuthInitializingCallback {
                override fun onSuccess() =
                    await({ NidOAuth.getState().takeIf { it !in notReady } }) { state ->
                        if (state == null) {
                            result.error("init", "네이버 SDK가 준비되지 않았다", null)
                        } else {
                            signIn(result)
                        }
                    }

                override fun onFailure(e: Exception) = result.error("init", e.message, null)
            }
        NidOAuth.initialize(activity, id, secret, name, ready)
    }

    private fun signIn(result: MethodChannel.Result) {
        val callback =
            object : NidOAuthCallback {
                private var answered = false

                override fun onSuccess() = once { await(NidOAuth::getRefreshToken) { finish(it, result) } }

                override fun onFailure(errorCode: String, errorDesc: String) =
                    once {
                        if (errorCode in canceled) {
                            result.success(null)
                        } else {
                            result.error(errorCode, errorDesc, null)
                        }
                    }

                // 로그인 화면이 강제로 닫히면 SDK가 두 번 답할 수 있다. 두 번째 답을 전하면 앱이 죽는다.
                private fun once(answer: () -> Unit) {
                    if (answered) return
                    answered = true
                    answer()
                }
            }
        NidOAuth.requestLogin(activity, callback)
    }

    /** 토큰은 서버가 갖는다. 기기에 남은 것은 지운다(네이버 서버에는 알리지 않는다). */
    private fun finish(refreshToken: String?, result: MethodChannel.Result) {
        val done =
            object : NidOAuthCallback {
                override fun onSuccess() = answer()

                override fun onFailure(errorCode: String, errorDesc: String) = answer()

                private fun answer() {
                    if (refreshToken == null) {
                        result.error("no_token", "네이버가 refresh token을 주지 않았다", null)
                    } else {
                        result.success(refreshToken)
                    }
                }
            }
        NidOAuth.logout(done)
    }

    /**
     * SDK는 저장한 값을 조금 늦게 보여 준다. 준비됐다고 알릴 때도 아직 키가 보이지 않는다.
     * [read]가 값을 줄 때까지 5초까지 기다리고, 끝내 없으면 null을 준다.
     */
    private fun <T : Any> await(read: () -> T?, tries: Int = 100, then: (T?) -> Unit) {
        val value = read()
        if (value != null || tries == 0) return then(value)
        Handler(Looper.getMainLooper()).postDelayed({ await(read, tries - 1, then) }, 50)
    }

    private companion object {
        val notReady =
            setOf(NidOAuthLoginState.NEED_INIT, NidOAuthLoginState.OAUTH_DATA_INITIALIZING)

        /** 로그인 화면을 닫은 것과, 동의 화면에서 취소한 것. */
        val canceled =
            setOf(NidOAuthErrorCode.CLIENT_USER_CANCEL.code, NidOAuthErrorCode.SERVER_ERROR_ACCESS_DENIED.code)
    }
}
