package com.gerigonder.credentialtest;

import android.content.Context;
import android.os.Bundle;
import com.android.billingclient.api.*;
import java.util.Collections;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;

/** Calls Google's API on-device without an account or checkout. Stores response codes and counts only. */
final class StoreBillingProbe {
    static void measure(Context context, Bundle result) throws InterruptedException {
        CountDownLatch connection = new CountDownLatch(1);
        BillingClient billing = BillingClient.newBuilder(context)
                .setListener((outcome, purchases) -> {})
                .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build()).build();
        try {
            billing.startConnection(new BillingClientStateListener() {
                @Override public void onBillingSetupFinished(BillingResult outcome) {
                    result.putInt("billing_connection_code", outcome.getResponseCode());
                    connection.countDown();
                }
                @Override public void onBillingServiceDisconnected() {}
            });
            if (!connection.await(18, TimeUnit.SECONDS)) throw new AssertionError("Billing connect timeout");
            QueryProductDetailsParams.Product selected = QueryProductDetailsParams.Product.newBuilder()
                    .setProductId("crystals_100").setProductType(BillingClient.ProductType.INAPP).build();
            CountDownLatch products = new CountDownLatch(1);
            billing.queryProductDetailsAsync(QueryProductDetailsParams.newBuilder()
                    .setProductList(Collections.singletonList(selected)).build(), (outcome, queried) -> {
                        result.putInt("billing_query_code", outcome.getResponseCode());
                        result.putInt("billing_product_count", queried.getProductDetailsList().size());
                        products.countDown();
                    });
            if (!products.await(18, TimeUnit.SECONDS)) throw new AssertionError("Billing product query timeout");
            CountDownLatch owned = new CountDownLatch(1);
            billing.queryPurchasesAsync(QueryPurchasesParams.newBuilder().setProductType(BillingClient.ProductType.INAPP)
                    .build(), (outcome, purchases) -> {
                        result.putInt("billing_restore_code", outcome.getResponseCode());
                        result.putInt("billing_owned_count", purchases.size());
                        owned.countDown();
                    });
            if (!owned.await(18, TimeUnit.SECONDS)) throw new AssertionError("Billing restore timeout");
        } finally {
            billing.endConnection();
        }
    }
    private StoreBillingProbe() {}
}
