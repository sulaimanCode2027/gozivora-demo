import { ApplicationConfig } from '@angular/core';
import { provideHttpClient } from '@angular/common/http';
import { provideClientHydration, withEventReplay } from '@angular/platform-browser';
import { provideRouter } from '@angular/router';
import { APP_NAME } from '@gozivora/shared';
import { Home } from './home';

export const appConfig: ApplicationConfig = {
  providers: [
    { provide: APP_NAME, useValue: 'customer' },
    provideHttpClient(),
    provideClientHydration(withEventReplay()),
    provideRouter([
      { path: '', component: Home },
      { path: 'orders', loadComponent: () => import('./orders').then((m) => m.Orders) },
      { path: '**', redirectTo: '' },
    ]),
  ],
};
