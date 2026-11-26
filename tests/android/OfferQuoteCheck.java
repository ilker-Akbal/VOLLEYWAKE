package com.gerigonder.billing;

public final class OfferQuoteCheck {
    public static void main(String[] args) {
        String initial = "buy|USD|990000";
        if (!OfferQuote.available("$0.99", "USD", 990000L)
                || OfferQuote.available("", "USD", 990000L)
                || OfferQuote.available("$0.00", "USD", 0L)
                || OfferQuote.available("$0.99", null, 990000L)
                || !OfferQuote.unchanged(initial, initial, initial)
                || OfferQuote.unchanged(null, initial, initial)
                || OfferQuote.unchanged(initial, initial, "buy|USD|1990000")
                || OfferQuote.unchanged(initial, "buy|EUR|990000", "buy|EUR|990000")
                || OfferQuote.unchanged(initial, initial, "other|USD|990000")) {
            throw new AssertionError("offer selection contract");
        }
    }
}
