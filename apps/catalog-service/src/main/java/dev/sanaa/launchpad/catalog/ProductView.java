package dev.sanaa.launchpad.catalog;

public record ProductView(String id, String name, String summary, Money price) {

    public record Money(int amountCents, String currency) {
    }
}
