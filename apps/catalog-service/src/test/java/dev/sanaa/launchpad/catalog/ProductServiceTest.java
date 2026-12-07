package dev.sanaa.launchpad.catalog;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import org.junit.jupiter.api.Test;

class ProductServiceTest {

    private final ProductService products = new ProductService();

    @Test
    void listsTheLaunchPadCatalog() {
        assertThat(products.list())
                .extracting(Product::id)
                .contains("gitops-baseline", "gke-skeleton", "progressive-delivery", "policy-pack");
    }

    @Test
    void findsAProductById() {
        Product product = products.get("policy-pack");

        assertThat(product.name()).isEqualTo("Policy pack");
        assertThat(product.priceCents()).isPositive();
    }

    @Test
    void unknownIdThrows() {
        assertThatThrownBy(() -> products.get("missing"))
                .isInstanceOf(ProductNotFoundException.class)
                .hasMessageContaining("missing");
    }
}
