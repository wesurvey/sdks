import { resolve } from 'node:path';
import { defineConfig } from '@rsbuild/core';
import { pluginBasicSsl } from '@rsbuild/plugin-basic-ssl';

const isDev = process.env.NODE_ENV === 'development';

export default defineConfig({
  plugins: [pluginBasicSsl()],
  resolve: {
    alias: isDev
      ? {
          '@wesurvey/web-sdk': resolve(__dirname, '../src'),
        }
      : {},
  },
});
