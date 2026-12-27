const express = require("express");
const router = express.Router();

const protect = require("../middleware/authMiddleware");
const {
    upsertReturnPolicy,
    getReturnPolicy,
    deleteReturnPolicy
} = require("../controllers/returnPolicyController");

router.use(protect);

router.post("/:productId", upsertReturnPolicy);
router.get("/:productId", getReturnPolicy);
router.delete("/:productId", deleteReturnPolicy);

module.exports = router;