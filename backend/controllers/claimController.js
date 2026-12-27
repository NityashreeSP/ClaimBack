const Claim = require("../models/Claim");
const Product = require("../models/Product");

// Helper: generate a readable unique claim reference
const generateClaimReference = () => {
    const year = new Date().getFullYear();
    const randomPart = Math.floor(10000 + Math.random() * 90000);
    return `CLM-${year}-${randomPart}`;
};

// 1. Create a new claim for a product
const createClaim = async (req, res) => {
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

        const { claimType, issueDescription, contactDetails = "" } = req.body;

        if (!claimType || !issueDescription) {
            return res.status(400).json({
                success: false,
                message: "Claim type and issue description are required"
            });
        }

        const claim = await Claim.create({
            user: req.user._id,
            product: product._id,
            claimReference: generateClaimReference(),
            claimType,
            issueDescription,
            contactDetails,
            status: "created",
            history: [
                {
                    status: "created",
                    note: "Claim created by customer"
                }
            ]
        });

        return res.status(201).json({
            success: true,
            message: "Claim created successfully",
            claim
        });
    } catch (error) {
        if (error.name === "ValidationError" || error.name === "CastError") {
            return res.status(400).json({
                success: false,
                message: error.message
            });
        }

        console.error("Create claim error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to create claim"
        });
    }
};

// 2. Get all claims for the logged-in user (optional filters)
const getClaims = async (req, res) => {
    try {
        const { status, claimType } = req.query;
        const filter = { user: req.user._id };

        if (status) filter.status = status;
        if (claimType) filter.claimType = claimType;

        const claims = await Claim.find(filter)
            .populate("product", "productName brand sellerName purchaseDate")
            .sort({ createdAt: -1 });

        return res.status(200).json({
            success: true,
            count: claims.length,
            claims
        });
    } catch (error) {
        console.error("Get claims error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to fetch claims"
        });
    }
};

// 3. Get a single claim by ID
const getClaimById = async (req, res) => {
    try {
        const claim = await Claim.findOne({
            _id: req.params.id,
            user: req.user._id
        }).populate("product", "productName brand sellerName orderId purchaseDate price");

        if (!claim) {
            return res.status(404).json({
                success: false,
                message: "Claim not found"
            });
        }

        return res.status(200).json({
            success: true,
            claim
        });
    } catch (error) {
        if (error.name === "CastError") {
            return res.status(400).json({
                success: false,
                message: "Invalid claim ID"
            });
        }

        console.error("Get claim error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to fetch claim"
        });
    }
};

// 4. Update claim status, contact details, outcome, or add a history note
const updateClaim = async (req, res) => {
    try {
        const claim = await Claim.findOne({
            _id: req.params.id,
            user: req.user._id
        });

        if (!claim) {
            return res.status(404).json({
                success: false,
                message: "Claim not found"
            });
        }

        const { status, note, contactDetails, outcome } = req.body;

        if (contactDetails !== undefined) claim.contactDetails = contactDetails;
        if (outcome !== undefined) claim.outcome = outcome;

        // If status changed or a note was provided, push to history timeline
        if (status && status !== claim.status) {
            claim.status = status;
            claim.history.push({
                status,
                note: note || `Status updated to ${status}`
            });
        } else if (note) {
            claim.history.push({
                status: claim.status,
                note
            });
        }

        await claim.save();

        return res.status(200).json({
            success: true,
            message: "Claim updated successfully",
            claim
        });
    } catch (error) {
        if (error.name === "ValidationError" || error.name === "CastError") {
            return res.status(400).json({
                success: false,
                message: error.message
            });
        }

        console.error("Update claim error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to update claim"
        });
    }
};

// 5. Delete a claim
const deleteClaim = async (req, res) => {
    try {
        const claim = await Claim.findOneAndDelete({
            _id: req.params.id,
            user: req.user._id
        });

        if (!claim) {
            return res.status(404).json({
                success: false,
                message: "Claim not found"
            });
        }

        return res.status(200).json({
            success: true,
            message: "Claim deleted successfully"
        });
    } catch (error) {
        if (error.name === "CastError") {
            return res.status(400).json({
                success: false,
                message: "Invalid claim ID"
            });
        }

        console.error("Delete claim error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to delete claim"
        });
    }
};

module.exports = {
    createClaim,
    getClaims,
    getClaimById,
    updateClaim,
    deleteClaim
};