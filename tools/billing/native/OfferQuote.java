package com.gerigonder.billing;

/** The cash amount and currency come from Play's localized, one-time buy option. */
final class OfferQuote {
    static boolean available(String formatted, String currency, long micros) {
        return formatted != null && !formatted.trim().isEmpty() && currency != null
                && currency.matches("[A-Z]{3}") && micros > 0;
    }

    static boolean unchanged(String clicked, String displayed, String refreshed) {
        return clicked != null && !clicked.isEmpty() && clicked.equals(displayed) && clicked.equals(refreshed);
    }

    private OfferQuote() { }
}
