const Product = require("../models/Product");
const Document = require("../models/Document");
const ReturnPolicy = require("../models/ReturnPolicy");
const Warranty = require("../models/Warranty");
const Claim = require("../models/Claim");
const Payment = require("../models/Payment");

const { getReturnSuggestion } = require("./returnPolicyController");
const { getWarrantySuggestion } = require("./warrantyController");
const { buildPaymentSummary } = require("./paymentController");

const getDashboardData = async (req, res) => {
    try {
        const userId = req.user._id;

        const [products, documents, policies, warranties, claims, payments] =
            await Promise.all([
                Product.find({ user: userId }).sort({ purchaseDate: -1 }),
                Document.find({ user: userId }),
                ReturnPolicy.find({ user: userId }).populate("product", "productName"),
                Warranty.find({ user: userId }).populate("product", "productName"),
                Claim.find({ user: userId }),
                Payment.find({ user: userId }).populate("product", "productName")
            ]);

        // Only count records belonging to products that still exist
        const activeProductIds = new Set(products.map((p) => String(p._id)));

        const validPolicies = policies.filter((p) => p.product && activeProductIds.has(String(p.product._id)));
        const validWarranties = warranties.filter((w) => w.product && activeProductIds.has(String(w.product._id)));
        const validPayments = payments.filter((p) => p.product && activeProductIds.has(String(p.product._id)));

        const recommendations = [];

        // 1. Product expenditure
        const totalExpenditure = products.reduce((sum, p) => sum + (p.price || 0), 0);

        // FIX: use w.product?._id (not String(w.product) which becomes "[object Object]")
        const productsWithDocs = new Set(
            documents
                .filter((d) => d.product && activeProductIds.has(String(d.product)))
                .map((d) => String(d.product))
        );
        const productsWithWarranty = new Set(
            validWarranties.map((w) => String(w.product._id))
        );

        products.forEach((product) => {
            const pId = String(product._id);
            const hasBillImage = Boolean(product.billImageUrl && product.billImageUrl.trim() !== "");

            if (!productsWithDocs.has(pId) && !hasBillImage) {
                recommendations.push({
                    type: "missing_invoice",
                    priority: "low",
                    productId: product._id,
                    productName: product.productName,
                    message: `${product.productName} has no invoice or document attached.`
                });
            }

            if (!productsWithWarranty.has(pId)) {
                recommendations.push({
                    type: "missing_warranty",
                    priority: "low",
                    productId: product._id,
                    productName: product.productName,
                    message: `${product.productName} has no warranty information recorded.`
                });
            }
        });

        // 2. Return Policy stats & recommendations
        let eligibleForReturn = 0;
        let upcomingReturnDeadlines = 0;

        validPolicies.forEach((policy) => {
            const result = getReturnSuggestion(policy);
            const productName = policy.product?.productName || "Product";

            if (["eligible", "expiring_soon", "expiring_today"].includes(result.status)) {
                eligibleForReturn++;
            }

            if (result.status === "expiring_soon" || result.status === "expiring_today") {
                upcomingReturnDeadlines++;
                recommendations.push({
                    type: "return_deadline",
                    priority: "high",
                    productId: policy.product._id,
                    productName,
                    message: `${productName}: ${result.suggestion}`
                });
            }
        });

        // 3. Warranty stats & recommendations
        let activeWarranties = 0;
        let expiringWarranties = 0;
        let expiredWarranties = 0;

        validWarranties.forEach((warranty) => {
            const result = getWarrantySuggestion(warranty);
            const productName = warranty.product?.productName || "Product";

            if (result.status === "active") {
                activeWarranties++;
            } else if (result.status === "expiring_soon" || result.status === "expiring_this_month") {
                activeWarranties++;
                expiringWarranties++;
                recommendations.push({
                    type: "warranty_expiring",
                    priority: result.status === "expiring_soon" ? "high" : "medium",
                    productId: warranty.product._id,
                    productName,
                    message: `${productName}: ${result.suggestion}`
                });
            } else if (result.status === "expired") {
                expiredWarranties++;
            }
        });

        // 4. Claims stats
        const activeClaims = claims.filter((c) => c.status !== "resolved").length;
        const resolvedClaims = claims.filter((c) => c.status === "resolved").length;

        // 5. Payments & EMI stats
        let activeEmis = 0;
        let totalOutstandingEmi = 0;
        let overdueInstallments = 0;

        validPayments.forEach((payment) => {
            if (payment.paymentMethod === "full_payment") return;

            const summary = buildPaymentSummary(payment);
            const productName = payment.product?.productName || "Product";

            if (!summary.isCompleted) {
                activeEmis++;
                totalOutstandingEmi += summary.outstandingBalance;
            }

            if (summary.overdueCount > 0) {
                overdueInstallments += summary.overdueCount;
                recommendations.push({
                    type: "emi_overdue",
                    priority: "high",
                    productId: payment.product._id,
                    productName,
                    message: `${productName} has ${summary.overdueCount} overdue EMI instalment(s).`
                });
            }
        });

        // Sort recommendations: high priority first, then keep ONLY 1 alert per product
        const priorityRank = { high: 1, medium: 2, low: 3 };
        recommendations.sort((a, b) => priorityRank[a.priority] - priorityRank[b.priority]);

        const seenProducts = new Set();
        const oneAlertPerProduct = recommendations.filter((rec) => {
            const key = String(rec.productId || rec.productName);
            if (seenProducts.has(key)) return false;
            seenProducts.add(key);
            return true;
        });

        return res.status(200).json({
            success: true,
            stats: {
                totalProducts: products.length,
                totalExpenditure,
                eligibleForReturn,
                upcomingReturnDeadlines,
                activeWarranties,
                expiringWarranties,
                expiredWarranties,
                activeClaims,
                resolvedClaims,
                activeEmis,
                totalOutstandingEmi,
                overdueInstallments
            },
            recommendations: oneAlertPerProduct,
            recentProducts: products.slice(0, 5)
        });
    } catch (error) {
        console.error("Dashboard error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to load dashboard data"
        });
    }
};

module.exports = {
    getDashboardData
};