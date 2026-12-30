import { mergeApplicationConfig } from '@angular/core';
import { RenderMode, provideServerRendering, withRoutes } from '@angular/ssr';
import { appConfig } from './app.config';

export const serverConfig = mergeApplicationConfig(appConfig, {
  providers: [
    provideServerRendering(withRoutes([
      { path: 'dashboard', renderMode: RenderMode.Client }, // private page: rendered in the browser only
      { path: '**', renderMode: RenderMode.Server }, // public pages: rendered on the server for SEO
    ])),
  ],
});
