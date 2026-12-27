const mongoose = require("mongoose");

const returnPolicySchema = new mongoose.Schema(
    {
        user: {
            type: mongoose.Schema.Types.ObjectId,
            ref: "User",
            required: true,
            index: true
        },
        product: {
            type: mongoose.Schema.Types.ObjectId,
            ref: "Product",
            required: true,
            unique: true, // One return policy record per product
            index: true
        },
        returnAvailable: {
            type: String,
            enum: ["yes", "no", "unknown"],
            required: true,
            default: "unknown"
        },
        returnPeriodDays: {
            type: Number,
            min: [0, "Return period cannot be negative"],
            default: 0
        },
        startsFrom: {
            type: String,
            enum: ["purchaseDate", "deliveryDate", "customDate"],
            default: "deliveryDate"
        },
        customStartDate: {
            type: Date,
            default: null
        },
        returnDeadline: {
            type: Date,
            default: null // Auto-calculated by our backend when saving
        },
        returnType: {
            type: String,
            enum: ["refund", "replacement", "exchange", "none"],
            default: "none"
        },
        conditions: {
            type: String,
            trim: true,
            default: "" // e.g., "Original packaging required"
        },
        policySource: {
            type: String,
            enum: ["seller_website", "bill", "manual_entry", "unknown"],
            default: "manual_entry"
        }
    },
    {
        timestamps: true
    }
);

const ReturnPolicy = mongoose.model("ReturnPolicy", returnPolicySchema);

module.exports = ReturnPolicy;