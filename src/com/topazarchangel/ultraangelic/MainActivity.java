package com.topazarchangel.ultraangelic;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.Intent;
import android.graphics.Color;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.speech.tts.TextToSpeech;
import java.util.Locale;
import android.util.Log;
import android.view.View;
import android.view.Window;
import android.webkit.ConsoleMessage;
import android.webkit.JavascriptInterface;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Toast;

/**
 * Archangel Ultra Angelic — Native Android Host Activity.
 * Hosts the self-contained AI Chat & Workforce Hub interface with native Android bridge helpers.
 */
public class MainActivity extends Activity {
    private WebView web;
    private TextToSpeech tts;
    private volatile boolean ttsReady = false;
    private volatile String pendingSpeech = null;

    private void initTextToSpeech() {
        tts = new TextToSpeech(this, status -> {
            if (status == TextToSpeech.SUCCESS && tts != null) {
                int r = tts.setLanguage(new Locale("en", "AU"));
                if (r == TextToSpeech.LANG_MISSING_DATA || r == TextToSpeech.LANG_NOT_SUPPORTED) {
                    tts.setLanguage(Locale.ENGLISH);
                }
                ttsReady = true;
                String queued = pendingSpeech;
                pendingSpeech = null;
                if (queued != null) {
                    speakNow(queued);
                }
            } else {
                Log.w("UltraAngelic", "Text-to-speech engine unavailable: " + status);
            }
        });
    }

    private void speakNow(String text) {
        if (tts == null) return;
        // TextToSpeech rejects very long single utterances; split on sentence/line boundaries.
        int max = TextToSpeech.getMaxSpeechInputLength() - 100;
        if (max < 500) max = 500;
        String remaining = text;
        boolean first = true;
        while (!remaining.isEmpty()) {
            String chunk;
            if (remaining.length() <= max) {
                chunk = remaining;
                remaining = "";
            } else {
                int cut = Math.max(remaining.lastIndexOf('\n', max), Math.max(remaining.lastIndexOf(". ", max), remaining.lastIndexOf(' ', max)));
                if (cut <= 0) cut = max;
                chunk = remaining.substring(0, cut + 1);
                remaining = remaining.substring(cut + 1);
            }
            tts.speak(chunk, first ? TextToSpeech.QUEUE_FLUSH : TextToSpeech.QUEUE_ADD, null, "aua-" + System.nanoTime());
            first = false;
        }
    }

    @SuppressLint({"SetJavaScriptEnabled", "AddJavascriptInterface"})
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        requestWindowFeature(Window.FEATURE_NO_TITLE);

        initTextToSpeech();
        web = new WebView(this);
        web.setBackgroundColor(0xFF0B1020);

        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setDatabaseEnabled(true);
        s.setAllowFileAccess(true);
        s.setAllowFileAccessFromFileURLs(false);
        s.setAllowUniversalAccessFromFileURLs(false);
        s.setTextZoom(100);
        s.setUseWideViewPort(true);
        s.setLoadWithOverviewMode(true);
        s.setCacheMode(WebSettings.LOAD_DEFAULT);

        web.addJavascriptInterface(new AndroidBridge(), "AndroidBridge");

        web.setWebChromeClient(new WebChromeClient() {
            @Override
            public boolean onConsoleMessage(ConsoleMessage m) {
                Log.i("UltraAngelic", m.message() + " @" + m.sourceId() + ":" + m.lineNumber());
                return true;
            }
        });

        web.setWebViewClient(new WebViewClient() {
            @Override
            public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest r) {
                Uri uri = r.getUrl();
                if (uri != null && ("https".equals(uri.getScheme()) || "http".equals(uri.getScheme()))) {
                    try {
                        startActivity(new Intent(Intent.ACTION_VIEW, uri));
                    } catch (Exception e) {
                        Log.w("UltraAngelic", "Unable to open URL: " + uri, e);
                    }
                    return true;
                }
                return false;
            }
        });

        setContentView(web);
        if (savedInstanceState != null) {
            web.restoreState(savedInstanceState);
        } else {
            web.loadUrl("file:///android_asset/index.html");
        }
    }

    public class AndroidBridge {
        @JavascriptInterface
        public boolean copyToClipboard(String text) {
            try {
                ClipboardManager cm = (ClipboardManager) getSystemService(Context.CLIPBOARD_SERVICE);
                if (cm != null) {
                    cm.setPrimaryClip(ClipData.newPlainText("Archangel Ultra Angelic", text));
                    runOnUiThread(() -> Toast.makeText(MainActivity.this, "Copied to clipboard", Toast.LENGTH_SHORT).show());
                    return true;
                }
            } catch (Exception e) {
                Log.e("UltraAngelic", "Clipboard error", e);
            }
            return false;
        }

        @JavascriptInterface
        public void showToast(String message) {
            runOnUiThread(() -> Toast.makeText(MainActivity.this, message, Toast.LENGTH_SHORT).show());
        }

        @JavascriptInterface
        public void setThemeBars(boolean isDark) {
            runOnUiThread(() -> {
                Window w = getWindow();
                int bg = isDark ? Color.parseColor("#0B1020") : Color.parseColor("#F8F6F1");
                w.setStatusBarColor(bg);
                w.setNavigationBarColor(bg);
                if (Build.VERSION.SDK_INT >= 23) {
                    View decor = w.getDecorView();
                    int flags = decor.getSystemUiVisibility();
                    if (isDark) {
                        flags &= ~View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR;
                    } else {
                        flags |= View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR;
                    }
                    if (Build.VERSION.SDK_INT >= 26) {
                        if (isDark) {
                            flags &= ~View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR;
                        } else {
                            flags |= View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR;
                        }
                    }
                    decor.setSystemUiVisibility(flags);
                }
            });
        }

        @JavascriptInterface
        public void shareText(String title, String text) {
            final String shareTitle = (title == null || title.trim().isEmpty()) ? "Archangel Ultra Angelic" : title;
            final String shareBody = text == null ? "" : text;
            runOnUiThread(() -> {
                try {
                    Intent send = new Intent(Intent.ACTION_SEND);
                    send.setType("text/plain");
                    send.putExtra(Intent.EXTRA_SUBJECT, shareTitle);
                    send.putExtra(Intent.EXTRA_TITLE, shareTitle);
                    send.putExtra(Intent.EXTRA_TEXT, shareBody);
                    startActivity(Intent.createChooser(send, shareTitle));
                } catch (Exception e) {
                    Log.e("UltraAngelic", "Share error", e);
                    Toast.makeText(MainActivity.this, "No app available to share with", Toast.LENGTH_SHORT).show();
                }
            });
        }

        @JavascriptInterface
        public void speakText(String text) {
            final String toSpeak = text == null ? "" : text.trim();
            if (toSpeak.isEmpty()) return;
            runOnUiThread(() -> {
                if (ttsReady) {
                    speakNow(toSpeak);
                } else {
                    pendingSpeech = toSpeak;
                }
            });
        }

        @JavascriptInterface
        public void stopSpeaking() {
            runOnUiThread(() -> {
                pendingSpeech = null;
                if (tts != null) {
                    try { tts.stop(); } catch (Exception e) { Log.w("UltraAngelic", "TTS stop error", e); }
                }
            });
        }

        @JavascriptInterface
        public boolean isSpeaking() {
            try {
                return tts != null && tts.isSpeaking();
            } catch (Exception e) {
                return false;
            }
        }

        @JavascriptInterface
        public String getAppInfo() {
            return "{\"name\":\"Archangel Ultra Angelic\",\"version\":\"1.3.0\",\"packageName\":\"com.topazarchangel.ultraangelic\"}";
        }
    }

    @Override
    protected void onSaveInstanceState(Bundle out) {
        super.onSaveInstanceState(out);
        web.saveState(out);
    }

    @Override
    protected void onPause() {
        super.onPause();
        pendingSpeech = null;
        if (tts != null) {
            try { tts.stop(); } catch (Exception ignored) { }
        }
        web.onPause();
    }

    @Override
    protected void onResume() {
        super.onResume();
        web.onResume();
    }

    @Override
    public void onBackPressed() {
        web.evaluateJavascript(
            "(function(){ return (window.__handleAndroidBack && window.__handleAndroidBack()) ? 'handled' : 'exit'; })()",
            value -> {
                if (value == null || !value.contains("handled")) {
                    finish();
                }
            }
        );
    }

    @Override
    protected void onDestroy() {
        if (tts != null) {
            try {
                tts.stop();
                tts.shutdown();
            } catch (Exception ignored) { }
            tts = null;
            ttsReady = false;
        }
        if (web != null) {
            web.destroy();
        }
        super.onDestroy();
    }
}
