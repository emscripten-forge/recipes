const path = require('path');

// Based on the rspack config of cockle's own tests.
module.exports = {
  mode: 'development',
  entry: './cockle_tester_web.js',
  resolve: {
    extensions: ['.js', '.wasm']
  },
  output: {
    filename: 'bundle.js',
    path: path.resolve(__dirname, 'dist')
  }
};
