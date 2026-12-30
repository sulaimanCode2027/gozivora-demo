import { isDevMode } from '@angular/core';
import { provideHttpClient } from '@angular/common/http';
import { bootstrapApplication } from '@angular/platform-browser';
import { provideRouter } from '@angular/router';
import { provideServiceWorker } from '@angular/service-worker';
import { APP_NAME } from '@gozivora/shared';
import { App } from './app/app';

bootstrapApplication(App, {
  providers: [
    { provide: APP_NAME, useValue: 'rider' },
    provideHttpClient(),
    provideRouter([]),
    provideServiceWorker('ngsw-worker.js', { enabled: !isDevMode() }),
  ],
}).catch(console.error);
