const { z } = require("zod");

// Registration validation
const registerSchema = z.object({
    fullName: z.string()
        .trim()
        .min(2, "Name must contain at least 2 characters")
        .max(50, "Name cannot exceed 50 characters"),

    email: z.string()
        .trim()
        .toLowerCase()
        .email("Please enter a valid email address"),

    password: z.string()
        .min(8, "Password must contain at least 8 characters"),

    phone: z.string()
    .trim()
    .optional()
});

// Login validation
const loginSchema = z.object({
    email: z.string()
        .trim()
        .toLowerCase()
        .email("Please enter a valid email address"),

    password: z.string()
        .min(1, "Password is required")
});

module.exports = {
    registerSchema,
    loginSchema
};