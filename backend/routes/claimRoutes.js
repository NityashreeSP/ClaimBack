const express = require("express");
const router = express.Router();

const protect = require("../middleware/authMiddleware");
const {
    createClaim,
    getClaims,
    getClaimById,
    updateClaim,
    deleteClaim
} = require("../controllers/claimController");

router.use(protect);

router.post("/:productId", createClaim);
router.get("/", getClaims);
router.get("/:id", getClaimById);
router.put("/:id", updateClaim);
router.delete("/:id", deleteClaim);

module.exports = router;