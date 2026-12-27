const mongoose = require("mongoose");

const claimSchema = new mongoose.Schema(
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
            index: true
        },
        claimReference: {
            type: String,
            unique: true,
            required: true
        },
        claimType: {
            type: String,
            enum: ["warranty", "return", "replacement", "repair"],
            required: [true, "Claim type is required"]
        },
        issueDescription: {
            type: String,
            required: [true, "Issue description is required"],
            trim: true
        },
        contactDetails: {
            type: String,
            trim: true,
            default: "" // Seller or manufacturer contact info
        },
        status: {
            type: String,
            enum: [
                "created",
                "contacted_seller",
                "awaiting_response",
                "in_progress",
                "resolved"
            ],
            default: "created"
        },
        outcome: {
            type: String,
            trim: true,
            default: "" // Final result, e.g., "Replaced with new unit"
        },
        history: [
            {
                status: {
                    type: String,
                    required: true
                },
                note: {
                    type: String,
                    default: ""
                },
                updatedAt: {
                    type: Date,
                    default: Date.now
                }
            }
        ]
    },
    {
        timestamps: true
    }
);

const Claim = mongoose.model("Claim", claimSchema);

module.exports = Claim;