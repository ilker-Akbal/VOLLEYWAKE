package com.gerigonder.privacy;

import android.app.Activity;
import android.graphics.Rect;
import android.os.Build;
import android.view.DisplayCutout;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.view.ViewTreeObserver;
import android.view.WindowManager;
import android.view.WindowInsets;
import android.widget.FrameLayout;
import android.widget.PopupWindow;
import androidx.annotation.NonNull;
import com.google.android.libraries.ads.mobile.sdk.banner.AdSize;
import com.google.android.libraries.ads.mobile.sdk.banner.AdView;
import com.google.android.libraries.ads.mobile.sdk.banner.BannerAd;
import com.google.android.libraries.ads.mobile.sdk.banner.BannerAdRequest;
import com.google.android.libraries.ads.mobile.sdk.common.AdLoadCallback;
import com.google.android.libraries.ads.mobile.sdk.common.LoadAdError;

/** UI-thread owner of one real anchored-adaptive view, initially invisible. */
final class BannerSlot {
    interface Listener {
        boolean allowed();
        void space(int request, int pixels);
    }
    private final Listener listener;
    private AdView view;
    private View surface;
    private FrameLayout host;
    private Rect safe;
    private Rect creative;
    private PopupWindow overlay;
    private int token = -1;
    private int reservation;
    private final ViewTreeObserver.OnGlobalLayoutListener layoutListener = this::checkGeometry;

    BannerSlot(Listener listener) { this.listener = listener; }

    private static Rect usable(View surface, View decor) {
        int[] root = new int[2];
        int[] position = new int[2];
        decor.getLocationOnScreen(root);
        surface.getLocationOnScreen(position);
        Rect rect = new Rect(root[0], root[1], root[0] + decor.getWidth(), root[1] + decor.getHeight());
        WindowInsets insets = decor.getRootWindowInsets();
        if (insets == null) return new Rect();
        if (Build.VERSION.SDK_INT >= 30) {
            android.graphics.Insets bars = insets.getInsetsIgnoringVisibility(
                    WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout());
            rect.set(rect.left + bars.left, rect.top + bars.top, rect.right - bars.right, rect.bottom - bars.bottom);
        } else {
            int left = insets.getStableInsetLeft(), top = insets.getStableInsetTop();
            int right = insets.getStableInsetRight(), bottom = insets.getStableInsetBottom();
            if (Build.VERSION.SDK_INT >= 28) {
                DisplayCutout cut = insets.getDisplayCutout();
                if (cut != null) {
                    left = Math.max(left, cut.getSafeInsetLeft());
                    top = Math.max(top, cut.getSafeInsetTop());
                    right = Math.max(right, cut.getSafeInsetRight());
                    bottom = Math.max(bottom, cut.getSafeInsetBottom());
                }
            }
            rect.set(rect.left + left, rect.top + top, rect.right - right, rect.bottom - bottom);
        }
        if (!rect.intersect(position[0], position[1], position[0] + surface.getWidth(), position[1] + surface.getHeight()))
            rect.setEmpty();
        return rect;
    }

    void load(Activity activity, View renderView, String unit, int request) {
        clear();
        View content = activity.findViewById(android.R.id.content);
        if (!(content instanceof FrameLayout) || renderView == null || unit.isEmpty() || !listener.allowed()) {
            listener.space(request, 0);
            return;
        }
        host = (FrameLayout) content;
        surface = renderView;
        safe = usable(surface, host.getRootView());
        float density = activity.getResources().getDisplayMetrics().density;
        int widthDp = (int) Math.floor(safe.width() / density);
        if (widthDp < 320 || safe.isEmpty()) {
            clear();
            listener.space(request, 0);
            return;
        }
        token = request;
        AdSize size = AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(activity, widthDp);
        AdView adView = new AdView(activity);
        view = adView;
        adView.setVisibility(View.INVISIBLE);
        host.addView(adView, new FrameLayout.LayoutParams(-2, -2));
        host.getViewTreeObserver().addOnGlobalLayoutListener(layoutListener);
        adView.loadAd(new BannerAdRequest.Builder(unit, size).build(), new AdLoadCallback<BannerAd>() {
            @Override public void onAdLoaded(@NonNull BannerAd ad) {
                activity.runOnUiThread(() -> {
                    if (view != adView || request != token) return;
                    if (!listener.allowed() || !safe.equals(usable(surface, host.getRootView()))) {
                        invalidate();
                        return;
                    }
                    int width = ad.getAdSize().getWidthInPixels(activity);
                    int height = ad.getAdSize().getHeightInPixels(activity);
                    if (width <= 0 || width > safe.width() || height <= 0 || height > safe.height()) {
                        invalidate();
                        return;
                    }
                    int[] render = new int[2];
                    surface.getLocationOnScreen(render);
                    int x = safe.left + (safe.width() - width) / 2;
                    creative = new Rect(x, safe.bottom - height, x + width, safe.bottom);
                    int gap = (int) Math.ceil(24 * density);
                    reservation = render[1] + surface.getHeight() - safe.bottom + height + gap;
                    if (reservation >= surface.getHeight() / 2) { invalidate(); return; }
                    listener.space(request, reservation);
                });
            }
            @Override public void onAdFailedToLoad(@NonNull LoadAdError error) {
                activity.runOnUiThread(() -> { if (view == adView && token == request) invalidate(); });
            }
        });
    }

    void confirm(int request, int pixels) {
        if (view == null || request != token || pixels != reservation || pixels <= 0) return;
        if (!listener.allowed() || !safe.equals(usable(surface, host.getRootView()))) { invalidate(); return; }
        if (overlay != null || creative == null) return;
        // The engine's opaque GL surface can composite above children of android.R.id.content.
        // A non-focusable app window covers only the creative; the game keeps input everywhere else.
        host.removeView(view);
        overlay = new PopupWindow(view, creative.width(), creative.height(), false);
        overlay.setInputMethodMode(PopupWindow.INPUT_METHOD_NOT_NEEDED);
        overlay.setOutsideTouchable(false);
        overlay.setAnimationStyle(0);
        int x = creative.left, y = creative.top;
        if (Build.VERSION.SDK_INT >= 29) {
            overlay.setIsLaidOutInScreen(true);
            overlay.setTouchModal(false);
        } else {
            int[] screen = new int[2], window = new int[2];
            host.getLocationOnScreen(screen);
            host.getLocationInWindow(window);
            x -= screen[0] - window[0];
            y -= screen[1] - window[1];
        }
        view.setVisibility(View.VISIBLE);
        try {
            overlay.showAtLocation(host, Gravity.TOP | Gravity.LEFT, x, y);
        } catch (WindowManager.BadTokenException removed) { invalidate(); }
    }

    private void checkGeometry() {
        if (view != null && !safe.equals(usable(surface, host.getRootView()))) invalidate();
    }

    void invalidate() {
        int previous = token;
        clear();
        if (previous >= 0) listener.space(previous, 0);
    }

    void clear() {
        token = -1;
        reservation = 0;
        creative = null;
        if (host != null && host.getViewTreeObserver().isAlive())
            host.getViewTreeObserver().removeOnGlobalLayoutListener(layoutListener);
        if (view != null) {
            AdView old = view;
            view = null;
            if (overlay != null) {
                overlay.dismiss();
                overlay = null;
            }
            old.setVisibility(View.GONE);
            if (old.getParent() instanceof ViewGroup) ((ViewGroup) old.getParent()).removeView(old);
            old.destroy();
        }
        host = null;
        surface = null;
    }
}
