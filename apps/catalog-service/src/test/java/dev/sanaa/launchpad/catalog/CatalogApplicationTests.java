package dev.sanaa.launchpad.catalog;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

@SpringBootTest
class CatalogApplicationTests {

    @Autowired
    private ProductService products;

    @Test
    void contextLoadsWithACatalog() {
        assertThat(products.list()).isNotEmpty();
    }
}
