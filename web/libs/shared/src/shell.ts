import { Component, inject, input } from '@angular/core';
import { RouterLink } from '@angular/router';
import { Auth } from './auth';

/** Header with the logo, the menu and the sign-in button. Used by all four apps. */
@Component({
  selector: 'gz-shell',
  imports: [RouterLink],
  template: `
    <header>
      <a routerLink="/" class="brand"><img src="/logo.svg" alt="GoZivora" width="142" height="38" /></a>
      <span class="area">{{ title() }}</span>
      <nav>
        <ng-content select="[menu]" />
        @if (auth.user(); as user) {
          <span class="muted">{{ user }}</span>
          <button class="quiet" (click)="auth.logout()">Sign out</button>
        } @else if (auth.ready()) {
          <button (click)="auth.login()">Sign in</button>
        }
      </nav>
    </header>
    <main>
      @if (auth.error()) { <p class="notice">{{ auth.error() }}</p> }
      <ng-content />
    </main>
    <footer class="muted">Map data © <a href="https://www.openstreetmap.org/copyright">OpenStreetMap contributors</a></footer>
  `,
})
export class Shell {
  readonly title = input('');
  protected readonly auth = inject(Auth);
}

export const statusLabel = { NEW: 'New', ACCEPTED: 'Accepted', PICKED_UP: 'On the way', DELIVERED: 'Delivered' };
export const mapLink = (o: { lat: number; lon: number }) =>
  `https://www.openstreetmap.org/?mlat=${o.lat}&mlon=${o.lon}#map=16/${o.lat}/${o.lon}`;
