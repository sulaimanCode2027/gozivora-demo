import { provideHttpClient } from '@angular/common/http';
import { bootstrapApplication } from '@angular/platform-browser';
import { provideRouter } from '@angular/router';
import { APP_NAME } from '@gozivora/shared';
import { App } from './app/app';

bootstrapApplication(App, {
  providers: [
    { provide: APP_NAME, useValue: 'admin' },
    provideHttpClient(),
    provideRouter([]),
  ],
}).catch(console.error);
