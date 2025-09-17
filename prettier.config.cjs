const path = require("path");

module.exports = {
  plugins: [path.resolve(__dirname, "prettier-plugins/mql")],
  tabWidth: 4,
  useTabs: false,
  printWidth: 120,
  overrides: [
    {
      files: "*.{mq4,mq5}",
      options: {
        parser: "mql",
      },
    },
  ],
};
