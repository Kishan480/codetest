const react = require("eslint-plugin-react");
const security = require("eslint-plugin-security");

module.exports = [
  security.configs.recommended,
  {
    files: ["**/*.{js,jsx}"],
    plugins: { react },
    languageOptions: {
      ecmaVersion: "latest",
      sourceType: "module",
      parserOptions: { ecmaFeatures: { jsx: true } },
      globals: { document: "readonly", window: "readonly", location: "readonly" },
    },
    rules: {
      "no-eval": "error",
      "no-unused-vars": "warn",
      "react/no-danger": "error",
      "no-implied-eval": "error",
    },
  },
];
