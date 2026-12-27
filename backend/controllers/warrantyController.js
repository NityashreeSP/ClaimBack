const Warranty = require("../models/Warranty");
const Product = require("../models/Product");

// Helper: calculate days remaining and warranty suggestion
const getWarrantySuggestion = (warranty) => {
    if (!warranty) {
        return {
            status: "unknown",
            daysRemaining: null,
            suggestion: "Warranty information is missing. Add it to track coverage."
        };
    }

    if (!warranty.hasWarranty || warranty.warrantyType === "none") {
        return {
            status: "no_warranty",
            daysRemaining: 0,
            suggestion: "No warranty is recorded for this product."
        };
    }

    if (!warranty.expiryDate) {
        return {
            status: "unknown",
            daysRemaining: null,
            suggestion: "Warranty expiry date could not be calculated. Please check start date and duration."
        };
    }

    const today = new Date();
    today.setHours(0, 0, 0, 0);

    const expiry = new Date(warranty.expiryDate);
    expiry.setHours(0, 0, 0, 0);

    const diffMs = expiry - today;
    const daysRemaining = Math.ceil(diffMs / (1000 * 60 * 60 * 24));

    if (daysRemaining < 0) {
        return {
            status: "expired",
            daysRemaining: 0,
            suggestion: "Your recorded warranty has expired."
        };
    }

    if (daysRemaining <= 7) {
        return {
            status: "expiring_soon",
            daysRemaining,
            suggestion: `Your warranty expires in ${daysRemaining} day(s)! Contact ${warranty.providerName || "the manufacturer"} if you notice any issues.`
        };
    }

    if (daysRemaining <= 30) {
        return {
            status: "expiring_this_month",
            daysRemaining,
            suggestion: `Your warranty is expiring in ${daysRemaining} days.`
        };
    }

    return {
        status: "active",
        daysRemaining,
        suggestion: `Warranty active (${daysRemaining} days remaining).`
    };
};

// 1. Add or update warranty for a product
const upsertWarranty = async (req, res) => {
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
            hasWarranty = true,
            warrantyType = "manufacturer",
            providerName = "",
            providerContact = "",
            startDate = null,
            durationMonths = 0,
            terms = "",
            warrantyDocument = null
        } = req.body;

        let computedStartDate = null;
        let expiryDate = null;

        if (hasWarranty && warrantyType !== "none") {
            computedStartDate = startDate
                ? new Date(startDate)
                : product.deliveryDate || product.purchaseDate;

            if (computedStartDate && durationMonths > 0) {
                expiryDate = new Date(computedStartDate);
                expiryDate.setMonth(expiryDate.getMonth() + Number(durationMonths));
            }
        }

        const warranty = await Warranty.findOneAndUpdate(
            { product: product._id, user: req.user._id },
            {
                user: req.user._id,
                product: product._id,
                hasWarranty,
                warrantyType: hasWarranty ? warrantyType : "none",
                providerName,
                providerContact,
                startDate: computedStartDate,
                durationMonths: hasWarranty ? Number(durationMonths) : 0,
                expiryDate,
                terms,
                warrantyDocument: warrantyDocument || null
            },
            {
                new: true,
                upsert: true,
                runValidators: true
            }
        );

        const statusInfo = getWarrantySuggestion(warranty);

        return res.status(200).json({
            success: true,
            message: "Warranty saved successfully",
            warranty,
            statusInfo
        });
    } catch (error) {
        if (error.name === "ValidationError" || error.name === "CastError") {
            return res.status(400).json({
                success: false,
                message: error.message
            });
        }

        console.error("Save warranty error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to save warranty"
        });
    }
};

// 2. Get warranty and status suggestion for a product
const getWarranty = async (req, res) => {
    try {
        const warranty = await Warranty.findOne({
            product: req.params.productId,
            user: req.user._id
        }).populate("warrantyDocument", "originalName documentType fileName");

        if (!warranty) {
            return res.status(404).json({
                success: false,
                message: "No warranty recorded for this product"
            });
        }

        const statusInfo = getWarrantySuggestion(warranty);

        return res.status(200).json({
            success: true,
            warranty,
            statusInfo
        });
    } catch (error) {
        console.error("Get warranty error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to fetch warranty"
        });
    }
};

// 3. Delete warranty for a product
const deleteWarranty = async (req, res) => {
    try {
        const warranty = await Warranty.findOneAndDelete({
            product: req.params.productId,
            user: req.user._id
        });

        if (!warranty) {
            return res.status(404).json({
                success: false,
                message: "Warranty not found"
            });
        }

        return res.status(200).json({
            success: true,
            message: "Warranty deleted successfully"
        });
    } catch (error) {
        console.error("Delete warranty error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to delete warranty"
        });
    }
};

module.exports = {
    upsertWarranty,
    getWarranty,
    deleteWarranty,
    getWarrantySuggestion
};