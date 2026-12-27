const express = require("express");
const router = express.Router();

const protect = require("../middleware/authMiddleware");
const {
    upsertWarranty,
    getWarranty,
    deleteWarranty
} = require("../controllers/warrantyController");

router.use(protect);

router.post("/:productId", upsertWarranty);
router.get("/:productId", getWarranty);
router.delete("/:productId", deleteWarranty);

module.exports = router;