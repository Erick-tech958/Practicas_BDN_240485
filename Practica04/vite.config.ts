import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import { fileURLToPath, URL } from 'node:url';

const docsRoot = fileURLToPath(new URL('./docs/', import.meta.url));

export default defineConfig({
  plugins: [react()],
  root: docsRoot,
  base: './',
  publicDir: '../data',
  build: {
    outDir: '../dist',
    emptyOutDir: true,
    rollupOptions: {
      input: {
        index: fileURLToPath(new URL('./docs/index.html', import.meta.url)),
        cases: fileURLToPath(new URL('./docs/casos-de-prueba.html', import.meta.url)),
      },
    },
  },
});
