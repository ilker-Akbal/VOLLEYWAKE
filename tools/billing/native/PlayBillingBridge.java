package com.gerigonder.billing;

import android.app.Activity;
import android.content.pm.PackageManager;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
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

/** Play supplies prices and purchase evidence. The verifier owns every grant and finalization. */
public final class PlayBillingBridge extends GodotPlugin {
    private static final int OK = BillingClient.BillingResponseCode.OK;
    private static final int UNAVAILABLE = BillingClient.BillingResponseCode.BILLING_UNAVAILABLE;
    private static final int ERROR = BillingClient.BillingResponseCode.DEVELOPER_ERROR;
    private static final int CANCELLED = BillingClient.BillingResponseCode.USER_CANCELED;
    private final Handler main = new Handler(Looper.getMainLooper());
    private final Map<String, String> displayedOffers = new HashMap<>();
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
        // Never put purchase tokens, account bindings or provider diagnostics in logcat.
        Log.i("VolleyBilling", kind + " code=" + data.optInt("code") + " state=" + data.optString("state"));
        emitSignal("billing_event", kind, data.toString());
    }

    private void state(String kind, String value, int code) {
        event(kind, object("state", value, "code", code));
    }

    @UsedByGodot public boolean saveStoreSession(String value) {
        return SecureSessionStore.save(getActivity(), value);
    }

    @UsedByGodot public String readStoreSession() {
        return SecureSessionStore.read(getActivity());
    }

    @UsedByGodot public String getStorePublicKey() { return SecureSessionStore.publicProofKey(); }
    @UsedByGodot public String signStoreRequest(String message) { return SecureSessionStore.sign(message); }
    @UsedByGodot public boolean saveStoreWallet(String envelope, int seconds) {
        return SecureSessionStore.saveWallet(getActivity(), envelope, seconds);
    }
    @UsedByGodot public boolean storeWalletCurrent() { return SecureSessionStore.walletCurrent(); }
    @UsedByGodot public String readStoreWallet() { return SecureSessionStore.readWallet(getActivity()); }

    @UsedByGodot public boolean canLaunch() {
        Activity activity = getActivity();
        if (activity == null) return false;
        try {
            return activity.getPackageManager().getApplicationInfo(activity.getPackageName(),
                    PackageManager.GET_META_DATA).metaData.getBoolean("com.gerigonder.LICENSE_CHECKOUT", false);
        } catch (PackageManager.NameNotFoundException error) {
            return false;
        }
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
                                if (offer == null || offer.getPriceAmountMicros() <= 0 || !offer.getPriceCurrencyCode().matches("[A-Z]{3}") || offer.getFormattedPrice().isEmpty()) { missing.put(product.getProductId()); continue; }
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

    @UsedByGodot public void launchPurchase(String id, String accountId, String displayedQuote) {
        main.post(() -> {
            BillingClient active = client;
            Activity activity = getActivity();
            if (!canLaunch() || active == null || !active.isReady() || activity == null) {
                state("flow", "unavailable", UNAVAILABLE); return;
            }
            String expected = displayedOffers.get(id);
            if (purchasing || expected == null || accountId == null || !accountId.matches("[0-9a-f]{64}")) {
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
                        || !expected.equals(displayedQuote) || !expected.equals(priceKey(offer)) || activity.isFinishing() || activity.isDestroyed()) {
                    purchasing = false;
                    state("flow", "failed", result.getResponseCode() == OK ? ERROR : result.getResponseCode()); return;
                }
                BillingFlowParams.ProductDetailsParams.Builder selection =
                        BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(product);
                if (offer.getOfferToken() != null && !offer.getOfferToken().isEmpty())
                    selection.setOfferToken(offer.getOfferToken());
                BillingFlowParams flow = BillingFlowParams.newBuilder().setObfuscatedAccountId(accountId)
                        .setProductDetailsParamsList(Collections.singletonList(selection.build())).build();
                int code = active.launchBillingFlow(activity, flow).getResponseCode();
                if (code != OK) purchasing = false;
                state("flow", code == OK ? "launched" : code == CANCELLED ? "cancelled" : "failed", code);
            }));
        });
    }

    private void sendPurchases(String source, int code, List<Purchase> purchases) {
        JSONArray items = new JSONArray();
        Activity activity = getActivity();
        if (code == OK && purchases != null && activity != null) {
            for (Purchase purchase : purchases) {
                if (!activity.getPackageName().equals(purchase.getPackageName())) continue;
                AccountIdentifiers owner = purchase.getAccountIdentifiers();
                String account = owner == null ? null : owner.getObfuscatedAccountId();
                int purchaseState = purchase.getPurchaseState();
                String value = purchaseState == Purchase.PurchaseState.PURCHASED ? "purchased"
                        : purchaseState == Purchase.PurchaseState.PENDING ? "pending" : "unknown";
                for (String id : purchase.getProducts())
                    items.put(object("product_id", id, "token", purchase.getPurchaseToken(), "state", value,
                            "account_id", account == null ? "" : account, "quantity", purchase.getQuantity(),
                            "acknowledged", purchase.isAcknowledged()));
            }
        }
        event("purchases", object("code", code, "source", source, "items", items));
    }

    @UsedByGodot public void restorePurchases() {
        main.post(() -> {
            BillingClient active = client;
            if (active == null || !active.isReady()) { sendPurchases("restore", UNAVAILABLE, null); return; }
            active.queryPurchasesAsync(QueryPurchasesParams.newBuilder().setProductType(BillingClient.ProductType.INAPP)
                    .build(), (result, purchases) -> main.post(() -> {
                        if (active == client) sendPurchases("restore", result.getResponseCode(), purchases);
                    }));
        });
    }

    @UsedByGodot public void releaseStore() {
        main.post(() -> {
            BillingClient previous = client;
            client = null;
            queryGeneration++;
            lifecycle++;
            connecting = purchasing = false;
            displayedOffers.clear();
            if (previous != null) previous.endConnection();
        });
    }

    @Override public void onMainDestroy() { releaseStore(); }
}
