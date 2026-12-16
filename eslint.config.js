// ESLint 9 : configuration « flat config » obligatoire
module.exports = [
  {
    files: ['src/**/*.js'],
    languageOptions: {
      ecmaVersion: 2022,
      sourceType: 'commonjs',
      globals: { require: 'readonly', module: 'writable',
        process: 'readonly', console: 'readonly' },
    },
    rules: {
      'no-unused-vars': ['error', { args: 'none' }],
      'no-undef': 'error',
      semi: ['error', 'always'],
    },
  },
];
