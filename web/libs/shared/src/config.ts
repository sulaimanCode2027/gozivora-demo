import { InjectionToken } from '@angular/core';

export type AppName = 'customer' | 'rider' | 'seller' | 'admin';
export const APP_NAME = new InjectionToken<AppName>('APP_NAME');

/**
 * Works out the API and Keycloak addresses from the page address, so the same Docker image
 * runs on any domain: rider.example.com -> https://api.example.com and https://auth.example.com
 */
export function publicUrls(hostname = location.hostname) {
  if (hostname === 'localhost') return { api: 'http://localhost:8080', auth: 'http://localhost:8081' };
  const domain = hostname.replace(/^(www|rider|seller|admin)\./, '');
  return { api: `https://api.${domain}`, auth: `https://auth.${domain}` };
}
