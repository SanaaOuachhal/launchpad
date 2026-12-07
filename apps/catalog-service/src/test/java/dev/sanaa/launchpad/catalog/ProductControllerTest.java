package dev.sanaa.launchpad.catalog;

import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

@WebMvcTest(ProductController.class)
class ProductControllerTest {

    @Autowired
    private MockMvc mvc;

    @MockitoBean
    private ProductService products;

    @Test
    void listsProductsWithTheConfiguredCurrency() throws Exception {
        when(products.list()).thenReturn(List.of(
                new Product("gitops-baseline", "GitOps baseline", "App-of-apps", 4900)));

        mvc.perform(get("/api/products"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value("gitops-baseline"))
                .andExpect(jsonPath("$[0].price.amountCents").value(4900))
                .andExpect(jsonPath("$[0].price.currency").value("MAD"));
    }

    @Test
    void missingProductIsANotFoundProblem() throws Exception {
        when(products.get("missing")).thenThrow(new ProductNotFoundException("missing"));

        mvc.perform(get("/api/products/missing"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.title").value("Product not found"))
                .andExpect(jsonPath("$.detail").value("Product 'missing' was not found."));
    }
}
