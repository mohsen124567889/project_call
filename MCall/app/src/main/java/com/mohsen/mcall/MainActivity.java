package com.mohsen.mcall;

import android.app.Activity;
import android.content.Intent;
import android.media.Ringtone;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Bundle;
import android.webkit.JavascriptInterface;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;

public class MainActivity extends Activity {
    private WebView webView;
    private ValueCallback<Uri[]> fileCallback;
    private Ringtone ringing;
    private static final int PICK_FILE = 4102;

    private class CallBridge {
        @JavascriptInterface public void startRinging() {
            runOnUiThread(() -> {
                stopRinging();
                Uri tone = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE);
                if (tone == null) tone = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);
                if (tone != null) {
                    ringing = RingtoneManager.getRingtone(MainActivity.this, tone);
                    if (ringing != null) ringing.play();
                }
            });
        }
        @JavascriptInterface public void stopRinging() {
            runOnUiThread(() -> MainActivity.this.stopRinging());
        }
    }

    private void stopRinging() {
        if (ringing != null) {
            if (ringing.isPlaying()) ringing.stop();
            ringing = null;
        }
    }

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().setStatusBarColor(android.graphics.Color.rgb(16, 16, 20));
        getWindow().setNavigationBarColor(android.graphics.Color.rgb(16, 16, 20));
        webView = new WebView(this);
        webView.setBackgroundColor(android.graphics.Color.rgb(16, 16, 20));
        WebSettings settings = webView.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        settings.setAllowFileAccess(true);
        settings.setMediaPlaybackRequiresUserGesture(false);
        webView.addJavascriptInterface(new CallBridge(), "AndroidCall");
        webView.setWebViewClient(new WebViewClient());
        webView.setWebChromeClient(new WebChromeClient() {
            @Override public boolean onShowFileChooser(WebView view, ValueCallback<Uri[]> callback, FileChooserParams params) {
                if (fileCallback != null) fileCallback.onReceiveValue(null);
                fileCallback = callback;
                String accept = "audio/*";
                String[] types = params.getAcceptTypes();
                if (types != null) {
                    for (String type : types) {
                        if (type != null && type.startsWith("image/")) { accept = "image/*"; break; }
                        if (type != null && type.startsWith("audio/")) accept = "audio/*";
                    }
                }
                Intent intent = new Intent(Intent.ACTION_GET_CONTENT);
                intent.addCategory(Intent.CATEGORY_OPENABLE);
                intent.setType(accept);
                startActivityForResult(Intent.createChooser(intent, accept.equals("image/*") ? "اختر صورة من المعرض" : "اختر ملفًا صوتيًا"), PICK_FILE);
                return true;
            }
        });
        setContentView(webView);
        webView.loadUrl("file:///android_asset/index.html");
    }

    @Override protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        if (requestCode == PICK_FILE && fileCallback != null) {
            Uri[] result = resultCode == RESULT_OK && data != null && data.getData() != null ? new Uri[]{data.getData()} : null;
            fileCallback.onReceiveValue(result);
            fileCallback = null;
        }
    }

    @Override protected void onDestroy() {
        stopRinging();
        super.onDestroy();
    }

    @Override public void onBackPressed() {
        if (webView != null && webView.canGoBack()) webView.goBack();
        else super.onBackPressed();
    }
}