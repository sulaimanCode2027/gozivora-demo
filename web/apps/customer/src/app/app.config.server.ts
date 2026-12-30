import { HTTP_TRANSFER_CACHE_ORIGIN_MAP } from '@angular/common/http';
import { mergeApplicationConfig } from '@angular/core';
import { RenderMode, provideServerRendering, withRoutes } from '@angular/ssr';
import { appConfig } from './app.config';

export const serverConfig = mergeApplicationConfig(appConfig, {
  providers: [
    // The server calls the API on the private network, the browser on the public address.
    // This map lets the browser reuse the data the server already loaded.
    {
      provide: HTTP_TRANSFER_CACHE_ORIGIN_MAP,
      useFactory: () => ({
        [process.env['API_INTERNAL_URL'] ?? 'http://localhost:8080']: process.env['API_PUBLIC_URL'] ?? 'http://localhost:8080',
      }),
    },
    provideServerRendering(withRoutes([
      { path: 'orders', renderMode: RenderMode.Client }, // private page: rendered in the browser only
      { path: '**', renderMode: RenderMode.Server }, // public pages: rendered on the server for SEO
    ])),
  ],
});
