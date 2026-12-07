package dev.sanaa.launchpad.catalog;

import java.util.List;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/products")
public class ProductController {

    private final ProductService products;
    private final String currency;

    public ProductController(
            ProductService products,
            @Value("${launchpad.catalog.currency:MAD}") String currency) {
        this.products = products;
        this.currency = currency;
    }

    @GetMapping
    public List<ProductView> list() {
        return products.list().stream().map(this::toView).toList();
    }

    @GetMapping("/{id}")
    public ProductView get(@PathVariable String id) {
        return toView(products.get(id));
    }

    private ProductView toView(Product product) {
        return new ProductView(
                product.id(),
                product.name(),
                product.summary(),
                new ProductView.Money(product.priceCents(), currency));
    }
}
