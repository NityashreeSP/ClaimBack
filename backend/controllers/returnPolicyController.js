const ReturnPolicy = require("../models/ReturnPolicy");
const Product = require("../models/Product");

// Helper: calculate days remaining and return eligibility suggestion
const getReturnSuggestion = (policy) => {
    if (!policy || policy.returnAvailable === "unknown") {
        return {
            status: "unknown",
            daysRemaining: null,
            suggestion: "Policy information unavailable. Please check with your seller."
        };
    }

    if (policy.returnAvailable === "no") {
        return {
            status: "not_eligible",
            daysRemaining: 0,
            suggestion: "No return facility is recorded for this product."
        };
    }

    if (!policy.returnDeadline) {
        return {
            status: "unknown",
            daysRemaining: null,
            suggestion: "Return deadline could not be calculated. Please check start date."
        };
    }

    // Compare dates at midnight so hours/minutes don't skew the day count
    const today = new Date();
    today.setHours(0, 0, 0, 0);

    const deadline = new Date(policy.returnDeadline);
    deadline.setHours(0, 0, 0, 0);

    const diffMs = deadline - today;
    const daysRemaining = Math.ceil(diffMs / (1000 * 60 * 60 * 24));

    if (daysRemaining < 0) {
        return {
            status: "expired",
            daysRemaining: 0,
            suggestion: "The recorded return window has expired."
        };
    }

    if (daysRemaining === 0) {
        return {
            status: "expiring_today",
            daysRemaining: 0,
            suggestion: "Today is the last recorded return day!"
        };
    }

    if (daysRemaining <= 2) {
        return {
            status: "expiring_soon",
            daysRemaining,
            suggestion: `Your return deadline is approaching! (${daysRemaining} day(s) left)`
        };
    }

    return {
        status: "eligible",
        daysRemaining,
        suggestion: `You can return this product within ${daysRemaining} days.`
    };
};

// 1. Add or update return policy for a product
const upsertReturnPolicy = async (req, res) => {
    try {
        const product = await Product.findOne({
            _id: req.params.productId,
            user: req.user._id
        });

        if (!product) {
            return res.status(404).json({
                success: false,
                message: "Product not found"
            });
        }

        const {
            returnAvailable,
            returnPeriodDays = 0,
            startsFrom = "deliveryDate",
            customStartDate = null,
            returnType = "none",
            conditions = "",
            policySource = "manual_entry"
        } = req.body;

        // Calculate returnDeadline automatically if return is available
        let returnDeadline = null;

        if (returnAvailable === "yes") {
            let startDate = null;

            if (startsFrom === "deliveryDate") {
                startDate = product.deliveryDate || product.purchaseDate;
            } else if (startsFrom === "purchaseDate") {
                startDate = product.purchaseDate;
            } else if (startsFrom === "customDate" && customStartDate) {
                startDate = new Date(customStartDate);
            }

            if (startDate) {
                returnDeadline = new Date(startDate);
                returnDeadline.setDate(returnDeadline.getDate() + Number(returnPeriodDays));
            }
        }

        const policy = await ReturnPolicy.findOneAndUpdate(
            { product: product._id, user: req.user._id },
            {
                user: req.user._id,
                product: product._id,
                returnAvailable,
                returnPeriodDays: returnAvailable === "yes" ? Number(returnPeriodDays) : 0,
                startsFrom,
                customStartDate: startsFrom === "customDate" ? customStartDate : null,
                returnDeadline,
                returnType: returnAvailable === "yes" ? returnType : "none",
                conditions,
                policySource
            },
            {
                new: true,
                upsert: true, // Create if it doesn't exist, update if it does
                runValidators: true
            }
        );

        const eligibility = getReturnSuggestion(policy);

        return res.status(200).json({
            success: true,
            message: "Return policy saved successfully",
            policy,
            eligibility
        });
    } catch (error) {
        if (error.name === "ValidationError" || error.name === "CastError") {
            return res.status(400).json({
                success: false,
                message: error.message
            });
        }

        console.error("Save return policy error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to save return policy"
        });
    }
};

// 2. Get return policy and eligibility suggestion for a product
const getReturnPolicy = async (req, res) => {
    try {
        const policy = await ReturnPolicy.findOne({
            product: req.params.productId,
            user: req.user._id
        });

        if (!policy) {
            return res.status(404).json({
                success: false,
                message: "No return policy recorded for this product"
            });
        }

        const eligibility = getReturnSuggestion(policy);

        return res.status(200).json({
            success: true,
            policy,
            eligibility
        });
    } catch (error) {
        console.error("Get return policy error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to fetch return policy"
        });
    }
};

// 3. Delete return policy for a product
const deleteReturnPolicy = async (req, res) => {
    try {
        const policy = await ReturnPolicy.findOneAndDelete({
            product: req.params.productId,
            user: req.user._id
        });

        if (!policy) {
            return res.status(404).json({
                success: false,
                message: "Return policy not found"
            });
        }

        return res.status(200).json({
            success: true,
            message: "Return policy deleted successfully"
        });
    } catch (error) {
        console.error("Delete return policy error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to delete return policy"
        });
    }
};

module.exports = {
    upsertReturnPolicy,
    getReturnPolicy,
    deleteReturnPolicy,
    getReturnSuggestion
};