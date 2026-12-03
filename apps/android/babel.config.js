module.exports = {
  presets: ["module:@react-native/babel-preset"],
  plugins: [
    [
      "babel-plugin-react-compiler",
      {
        target: "19",
        panicThreshold: "all_errors",
        sources: (filename) => /[/\\]apps[/\\]android[/\\]src[/\\]/.test(filename),
      },
    ],
    "@babel/plugin-transform-export-namespace-from",
  ],
  overrides: [
    {
      test: /[/\\]effect[/\\]dist[/\\]ConfigProvider\.js$/,
      plugins: [
        ({ types }) => ({
          visitor: {
            MetaProperty(path) {
              if (path.node.meta.name === "import" && path.node.property.name === "meta") {
                path.replaceWith(types.objectExpression([]));
              }
            },
          },
        }),
      ],
    },
  ],
};
