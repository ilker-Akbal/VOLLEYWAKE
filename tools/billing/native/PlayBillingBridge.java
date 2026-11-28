package com.gerigonder.billing;

import android.app.Activity;
import android.content.Context;
import android.net.ConnectivityManager;
import android.net.NetworkCapabilities;
import android.content.pm.PackageManager;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import android.util.Base64;
import android.os.Bundle;
import androidx.annotation.NonNull;
import com.android.billingclient.api.*;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/** Play supplies prices and purchase evidence. Godot commits delivery before requesting finalization. */
public final class PlayBillingBridge extends GodotPlugin {
    private static final int OK = BillingClient.BillingResponseCode.OK;
    private static final int UNAVAILABLE = BillingClient.BillingResponseCode.BILLING_UNAVAILABLE;
    private static final int ERROR = BillingClient.BillingResponseCode.DEVELOPER_ERROR;
    private static final int CANCELLED = BillingClient.BillingResponseCode.USER_CANCELED;
    private final Handler main = new Handler(Looper.getMainLooper());
    private final Map<String, String> displayedOffers = new HashMap<>();
    private final Map<String, Purchase> verified = new HashMap<>();
    private final Set<String> finishing = new HashSet<>();
    private BillingClient client;
    private boolean connecting;
    private boolean purchasing;
    private int queryGeneration;
    private int lifecycle;

    public PlayBillingBridge(Godot godot) { super(godot); }

    @NonNull @Override public String getPluginName() { return "VolleyPlayBilling"; }

    @NonNull @Override public Set<SignalInfo> getPluginSignals() {
        return Collections.singleton(new SignalInfo("billing_event", String.class, String.class));
    }

    private static JSONObject object(Object... pairs) {
        JSONObject value = new JSONObject();
        try {
            for (int i = 0; i < pairs.length; i += 2) value.put((String) pairs[i], pairs[i + 1]);
        } catch (JSONException error) {
            throw new IllegalArgumentException("Invalid billing event field", error);
        }
        return value;
    }

    private void event(String kind, JSONObject data) {
        // Never put purchase tokens, signatures or provider diagnostics in logcat.
        Log.i("VolleyBilling", kind + " code=" + data.optInt("code") + " state=" + data.optString("state"));
        emitSignal("billing_event", kind, data.toString());
    }

    private void state(String kind, String value, int code) {
        event(kind, object("state", value, "code", code));
    }

    private Bundle settings() {
        Activity activity = getActivity();
        if (activity != null) {
            try {
                Bundle meta = activity.getPackageManager().getApplicationInfo(activity.getPackageName(),
                        PackageManager.GET_META_DATA).metaData;
                if (meta != null) return meta;
            } catch (PackageManager.NameNotFoundException ignored) { }
        }
        return Bundle.EMPTY;
    }

    @UsedByGodot public boolean canLaunch() {
        return settings().getBoolean("com.gerigonder.STORE_CHECKOUT", false) && canVerifyRestore();
    }

    @UsedByGodot public boolean canVerifyRestore() {
        return !settings().getString("com.gerigonder.PLAY_PUBLIC_KEY", "").isEmpty();
    }

    @UsedByGodot public void connectStore() {
        main.post(() -> {
            Activity activity = getActivity();
            if (activity == null) { state("connection", "unavailable", UNAVAILABLE); return; }
            if (client != null && client.isReady()) { state("connection", "ready", OK); return; }
            if (connecting) return;
            connecting = true;
            if (client == null) {
                int generation = ++lifecycle;
                client = BillingClient.newBuilder(activity.getApplicationContext())
                        .setListener((result, purchases) -> main.post(() -> {
                            if (generation != lifecycle || client == null) return;
                            purchasing = false;
                            int code = result.getResponseCode();
                            if (code == CANCELLED) state("flow", "cancelled", code);
                            else if (code != OK) state("flow", "failed", code);
                            sendPurchases("update", code, purchases);
                        }))
                        .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
                        .enableAutoServiceReconnection().build();
            }
            BillingClient active = client;
            active.startConnection(new BillingClientStateListener() {
                @Override public void onBillingSetupFinished(@NonNull BillingResult result) {
                    main.post(() -> {
                        if (client != active) return;
                        connecting = false;
                        int code = result.getResponseCode();
                        state("connection", code == OK ? "ready" : "unavailable", code);
                    });
                }
                @Override public void onBillingServiceDisconnected() {
                    main.post(() -> {
                        if (client != active) return;
                        connecting = false;
                        purchasing = false;
                        displayedOffers.clear();
                        state("connection", "disconnected", BillingClient.BillingResponseCode.SERVICE_DISCONNECTED);
                    });
                }
            });
        });
    }

    private static List<QueryProductDetailsParams.Product> products(JSONArray ids) throws JSONException {
        if (ids.length() < 1 || ids.length() > 20) throw new JSONException("Invalid product count");
        List<QueryProductDetailsParams.Product> result = new ArrayList<>();
        Set<String> seen = new HashSet<>();
        for (int i = 0; i < ids.length(); i++) {
            String id = ids.getString(i);
            if (!id.matches("[a-z0-9][a-z0-9._]{0,99}") || !seen.add(id)) throw new JSONException("Invalid product");
            result.add(QueryProductDetailsParams.Product.newBuilder().setProductId(id)
                    .setProductType(BillingClient.ProductType.INAPP).build());
        }
        return result;
    }

    private static ProductDetails.OneTimePurchaseOfferDetails buyOffer(ProductDetails product) {
        List<ProductDetails.OneTimePurchaseOfferDetails> offers = product.getOneTimePurchaseOfferDetailsList();
        if (offers != null) {
            for (ProductDetails.OneTimePurchaseOfferDetails offer : offers) {
                if (offer.getRentalDetails() == null && offer.getPreorderDetails() == null
                        && offer.getOfferId() == null) return offer;
            }
            return null;
        }
        return product.getOneTimePurchaseOfferDetails();
    }

    private static String priceKey(ProductDetails.OneTimePurchaseOfferDetails offer) {
        return offer.getPurchaseOptionId() + "|" + offer.getPriceCurrencyCode() + "|" + offer.getPriceAmountMicros();
    }

    private void metadata(int code, JSONArray items, JSONArray unfetched) {
        event("products", object("code", code, "items", items, "unfetched", unfetched));
    }

    @UsedByGodot public void queryProducts(String idsJson) {
        main.post(() -> {
            int currentQuery = ++queryGeneration;
            displayedOffers.clear();
            JSONArray ids;
            List<QueryProductDetailsParams.Product> requested;
            try {
                ids = new JSONArray(idsJson);
                requested = products(ids);
            } catch (JSONException error) {
                metadata(ERROR, new JSONArray(), new JSONArray()); return;
            }
            BillingClient active = client;
            if (active == null || !active.isReady()) { metadata(UNAVAILABLE, new JSONArray(), ids); return; }
            active.queryProductDetailsAsync(QueryProductDetailsParams.newBuilder().setProductList(requested).build(),
                    (result, response) -> main.post(() -> {
                        if (active != client || currentQuery != queryGeneration) return;
                        JSONArray found = new JSONArray();
                        JSONArray missing = new JSONArray();
                        if (result.getResponseCode() == OK) {
                            for (ProductDetails product : response.getProductDetailsList()) {
                                ProductDetails.OneTimePurchaseOfferDetails offer = buyOffer(product);
                                if (offer == null || !OfferQuote.available(offer.getFormattedPrice(), offer.getPriceCurrencyCode(), offer.getPriceAmountMicros())) { missing.put(product.getProductId()); continue; }
                                displayedOffers.put(product.getProductId(), priceKey(offer));
                                found.put(object("id", product.getProductId(), "title", product.getName(),
                                        "description", product.getDescription(), "price", offer.getFormattedPrice(),
                                        "quote", priceKey(offer), "currency", offer.getPriceCurrencyCode(), "price_micros", offer.getPriceAmountMicros()));
                            }
                            for (UnfetchedProduct item : response.getUnfetchedProductList()) missing.put(item.getProductId());
                        } else {
                            metadata(result.getResponseCode(), found, ids); return;
                        }
                        metadata(result.getResponseCode(), found, missing);
                    }));
        });
    }

    @UsedByGodot public void launchPurchase(String id, String displayedQuote) {
        main.post(() -> {
            BillingClient active = client;
            Activity activity = getActivity();
            if (!canLaunch() || active == null || !active.isReady() || activity == null) {
                state("flow", "unavailable", UNAVAILABLE); return;
            }
            String expected = displayedOffers.get(id);
            if (purchasing || expected == null) {
                state("flow", "failed", ERROR); return;
            }
            purchasing = true;
            QueryProductDetailsParams.Product selected = QueryProductDetailsParams.Product.newBuilder()
                    .setProductId(id).setProductType(BillingClient.ProductType.INAPP).build();
            QueryProductDetailsParams query = QueryProductDetailsParams.newBuilder()
                    .setProductList(Collections.singletonList(selected)).build();
            active.queryProductDetailsAsync(query, (result, response) -> main.post(() -> {
                if (active != client) return;
                List<ProductDetails> found = response.getProductDetailsList();
                ProductDetails product = found.size() == 1 ? found.get(0) : null;
                ProductDetails.OneTimePurchaseOfferDetails offer = product == null ? null : buyOffer(product);
                if (result.getResponseCode() != OK || offer == null || !id.equals(product.getProductId())
                        || !OfferQuote.unchanged(displayedQuote, expected, priceKey(offer)) || activity.isFinishing() || activity.isDestroyed()) {
                    purchasing = false;
                    state("flow", "failed", result.getResponseCode() == OK ? ERROR : result.getResponseCode()); return;
                }
                BillingFlowParams.ProductDetailsParams.Builder selection =
                        BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(product);
                if (offer.getOfferToken() != null && !offer.getOfferToken().isEmpty())
                    selection.setOfferToken(offer.getOfferToken());
                BillingFlowParams flow = BillingFlowParams.newBuilder()
                        .setProductDetailsParamsList(Collections.singletonList(selection.build())).build();
                int code = active.launchBillingFlow(activity, flow).getResponseCode();
                if (code != OK) purchasing = false;
                state("flow", code == OK ? "launched" : code == CANCELLED ? "cancelled" : "failed", code);
            }));
        });
    }

    private static boolean online(Activity activity) {
        if (activity == null) return false;
        ConnectivityManager manager = (ConnectivityManager) activity.getSystemService(Context.CONNECTIVITY_SERVICE);
        if (manager == null) return false;
        NetworkCapabilities network = manager.getNetworkCapabilities(manager.getActiveNetwork());
        return network != null && network.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED);
    }

    private void sendPurchases(String source, int code, List<Purchase> purchases) {
        sendPurchases(source, code, purchases, false);
    }

    private void sendPurchases(String source, int code, List<Purchase> purchases, boolean requested) {
        JSONArray items = new JSONArray();
        Activity activity = getActivity();
        boolean complete = code == OK && purchases != null && activity != null && source.equals("restore");
        if (code == OK && purchases != null && activity != null) {
            for (Purchase purchase : purchases) {
                if (!activity.getPackageName().equals(purchase.getPackageName())) { complete = false; continue; }
                List<String> ids = purchase.getProducts();
                if (ids.size() != 1 || purchase.getPurchaseToken().isEmpty()) { complete = false; continue; }
                String id = ids.get(0);
                String digest = PlayReceipt.digest(purchase.getPurchaseToken());
                String state = "invalid";
                boolean authentic = false;
                try {
                    String original = purchase.getOriginalJson();
                    JSONObject signedData = new JSONObject(original);
                    String publicKey = settings().getString("com.gerigonder.PLAY_PUBLIC_KEY", "");
                    authentic = canVerifyRestore() && PlayReceipt.verifies(Base64.decode(publicKey, Base64.DEFAULT),
                            original, Base64.decode(purchase.getSignature(), Base64.DEFAULT));
                    int raw = signedData.optInt("purchaseState", -1);
                    if (purchase.getPurchaseState() == Purchase.PurchaseState.PENDING) state = "pending";
                    else if (authentic && raw == 1) state = "revoked";
                    else if (authentic && raw == 0 && purchase.getPurchaseState() == Purchase.PurchaseState.PURCHASED)
                        state = "purchased";
                    if (state.equals("purchased")) verified.put(digest, purchase);
                    if (state.equals("revoked")) verified.remove(digest);
                } catch (JSONException | IllegalArgumentException invalid) {
                    authentic = false;
                }
                if (!authentic || state.equals("invalid")) complete = false;
                items.put(object("product_id", id, "digest", digest, "state", state, "verified", authentic,
                        "evidence", authentic && !state.equals("pending") ? purchase.getPurchaseToken() : "",
                        "quantity", purchase.getQuantity(), "needs_finish", state.equals("purchased"),
                        "acknowledged", purchase.isAcknowledged()));
            }
        }
        event("purchases", object("code", code, "source", source, "requested", requested, "items", items, "complete", complete, "online", complete && online(activity)));
    }

    @UsedByGodot public void restorePurchases(boolean userRequested) {
        main.post(() -> {
            BillingClient active = client;
            if (active == null || !active.isReady()) { sendPurchases("restore", UNAVAILABLE, null, userRequested); return; }
            active.queryPurchasesAsync(QueryPurchasesParams.newBuilder().setProductType(BillingClient.ProductType.INAPP)
                    .build(), (result, purchases) -> main.post(() -> {
                        if (active == client) sendPurchases("restore", result.getResponseCode(), purchases, userRequested);
                    }));
        });
    }

    @UsedByGodot public void finalizePurchase(String digest, String action) {
        main.post(() -> {
            Purchase purchase = verified.get(digest);
            BillingClient active = client;
            if (!canVerifyRestore() || purchase == null || active == null || !active.isReady()) {
                event("final", object("digest", digest, "code", UNAVAILABLE)); return;
            }
            String id = purchase.getProducts().get(0);
            boolean permanent = "remove_ads".equals(id) || "starter_pack".equals(id);
            if (!permanent && !canLaunch()) {
                event("final", object("digest", digest, "code", UNAVAILABLE)); return;
            }
            if (!(permanent ? "acknowledge" : "consume").equals(action)) {
                event("final", object("digest", digest, "code", ERROR)); return;
            }
            if (!finishing.add(digest)) return;
            main.postDelayed(() -> {
                if (active == client && finishing.remove(digest))
                    event("final", object("digest", digest, "code", BillingClient.BillingResponseCode.SERVICE_UNAVAILABLE));
            }, 40000);
            String token = purchase.getPurchaseToken();
            if (permanent && purchase.isAcknowledged()) {
                completed(active, digest, OK);
            } else if (permanent) {
                active.acknowledgePurchase(AcknowledgePurchaseParams.newBuilder().setPurchaseToken(token).build(),
                        result -> main.post(() -> completed(active, digest, result.getResponseCode())));
            } else {
                active.consumeAsync(ConsumeParams.newBuilder().setPurchaseToken(token).build(),
                        (result, returned) -> main.post(() -> completed(active, digest,
                                token.equals(returned) ? result.getResponseCode() : ERROR)));
            }
        });
    }

    private void completed(BillingClient active, String digest, int code) {
        if (active != client) return;
        finishing.remove(digest);
        if (code == OK) verified.remove(digest);
        event("final", object("digest", digest, "code", code));
    }

    @Override public void onMainResume() {
        super.onMainResume();
        // Recover a closed Play sheet whose response was lost while the activity was stopped.
        main.postDelayed(() -> {
            Activity activity = getActivity();
            if (purchasing && activity != null && activity.hasWindowFocus()) {
                purchasing = false;
                state("flow", "failed", BillingClient.BillingResponseCode.SERVICE_UNAVAILABLE);
                restorePurchases(false);
            }
        }, 2000);
    }

    @UsedByGodot public void releaseStore() {
        main.post(() -> {
            BillingClient previous = client;
            client = null;
            queryGeneration++;
            lifecycle++;
            verified.clear();
            finishing.clear();
            connecting = purchasing = false;
            displayedOffers.clear();
            if (previous != null) previous.endConnection();
        });
    }

    @Override public void onMainDestroy() { releaseStore(); }
}
