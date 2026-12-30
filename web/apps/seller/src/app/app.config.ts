import { ApplicationConfig } from '@angular/core';
import { provideHttpClient } from '@angular/common/http';
import { provideClientHydration, withEventReplay } from '@angular/platform-browser';
import { provideRouter } from '@angular/router';
import { APP_NAME } from '@gozivora/shared';
import { Landing } from './landing';

export const appConfig: ApplicationConfig = {
  providers: [
    { provide: APP_NAME, useValue: 'seller' },
    provideHttpClient(),
    provideClientHydration(withEventReplay()),
    provideRouter([
      { path: '', component: Landing },
      { path: 'dashboard', loadComponent: () => import('./dashboard').then((m) => m.Dashboard) },
      { path: '**', redirectTo: '' },
    ]),
  ],
};
