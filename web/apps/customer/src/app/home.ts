import { Component, RESPONSE_INIT, inject } from '@angular/core';
import { rxResource } from '@angular/core/rxjs-interop';
import { RouterLink } from '@angular/router';
import { Api, Shell } from '@gozivora/shared';
import { catchError, of } from 'rxjs';

@Component({
  imports: [Shell, RouterLink],
  template: `
    <gz-shell>
      <a menu routerLink="/orders">My orders</a>
      <h1>Order from stores near you</h1>
      <h1>Order from your favourite stores</h1>
      <p class="muted">Choose something, enter your address and follow the rider live.</p>
      @if (stores.value(); as list) {
        <div class="grid">
          @for (store of list; track store.id) {
            <article class="card">
              <h2>{{ store.name }}</h2>
              <p class="muted">{{ store.city }}, {{ store.country }}</p>
              <div class="row">
                @for (item of store.items; track item) {
                  <a class="button" style="color: #fff; text-decoration: none" routerLink="/orders"
                     [queryParams]="{ store: store.id, item }">{{ item }}</a>
                }
              </div>
            </article>
          } @empty { <p class="notice">Stores are not available right now. Reload the page in a minute.</p> }
        </div>
      }
    </gz-shell>
  `,
})
export class Home {
  private readonly response = inject(RESPONSE_INIT, { optional: true });
  private readonly api = inject(Api);

  protected readonly stores = rxResource({
    stream: () => this.api.stores().pipe(catchError(() => {
      if (this.response) this.response.headers = { 'Cache-Control': 'no-store' }; // never cache an error page
      return of([]);
    })),
  });
}
