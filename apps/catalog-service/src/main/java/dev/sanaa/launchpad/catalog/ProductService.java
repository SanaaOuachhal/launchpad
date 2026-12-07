package dev.sanaa.launchpad.catalog;

import java.util.List;
import org.springframework.stereotype.Service;

@Service
public class ProductService {

    private final List<Product> products = List.of(
            new Product(
                    "gitops-baseline",
                    "GitOps baseline",
                    "App-of-apps, environment overlays, and continuous Argo CD sync.",
                    4900),
            new Product(
                    "gke-skeleton",
                    "GKE skeleton",
                    "VPC-native Google Kubernetes Engine module with Workload Identity and remote state.",
                    7900),
            new Product(
                    "progressive-delivery",
                    "Progressive delivery",
                    "Canary steps for this service with Argo Rollouts.",
                    6900),
            new Product(
                    "policy-pack",
                    "Policy pack",
                    "Kyverno rules that reject latest tags and pods without resource limits.",
                    3900));

    public List<Product> list() {
        return products;
    }

    public Product get(String id) {
        return products.stream()
                .filter(product -> product.id().equals(id))
                .findFirst()
                .orElseThrow(() -> new ProductNotFoundException(id));
    }
}
