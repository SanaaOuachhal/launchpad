package dev.sanaa.launchpad.catalog;

public class ProductNotFoundException extends RuntimeException {

    public ProductNotFoundException(String id) {
        super("Product '" + id + "' was not found.");
    }
}
