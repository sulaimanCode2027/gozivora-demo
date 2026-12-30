import { Component, DestroyRef, effect, inject, signal } from '@angular/core';
import { Router } from '@angular/router';
import { Api, Auth, Order, Place, Shell, mapLink, statusLabel } from '@gozivora/shared';

@Component({
  imports: [Shell],
  template: `
    <gz-shell>
      <h1>My orders</h1>
      @if (!auth.user()) {
        <p>Sign in to place and follow your orders.</p>
      } @else {
        @if (item()) {
          <section class="card">
            <h2>Deliver {{ item() }} to</h2>
            <form class="row" style="margin-top: 12px" (submit)="$event.preventDefault(); search(address.value)">
              <input #address type="search" aria-label="Delivery address" placeholder="Street, city" required />
              <button>Find address</button>
            </form>
            @for (place of places(); track $index) {
              <p class="row between">{{ place.label }} <button (click)="order(place)">Deliver here</button></p>
            }
          </section>
        }
        @if (message()) { <p class="notice" role="status">{{ message() }}</p> }
        <div class="list">
          @for (o of orders(); track o.id) {
            <article class="card">
              <div class="row between">
                <h2>{{ o.item }}, {{ o.store }}</h2>
                <span class="status {{ o.status }}">{{ label[o.status] }}</span>
              </div>
              <p class="muted">Last position: <a [href]="map(o)" target="_blank" rel="noopener">{{ o.lat.toFixed(4) }}, {{ o.lon.toFixed(4) }}</a></p>
              @if (o.status === 'DELIVERED') { <button class="quiet" (click)="photo(o)">Show delivery photo</button> }
            </article>
          } @empty { <p class="muted">No orders yet. Choose something on the home page.</p> }
        </div>
      }
    </gz-shell>
  `,
})
export class Orders {
  protected readonly auth = inject(Auth);
  private readonly api = inject(Api);
  private readonly router = inject(Router);
  private readonly stop = new Map<string, () => void>();

  /** Filled from the address: /orders?store=casa-pizza&item=Margherita */
  readonly store = signal(new URLSearchParams(location.search).get('store'));
  readonly item = signal(new URLSearchParams(location.search).get('item'));
  protected readonly places = signal<Place[]>([]);
  protected readonly orders = signal<Order[]>([]);
  protected readonly message = signal('');
  protected readonly label = statusLabel;
  protected readonly map = mapLink;

  constructor() {
    effect(() => { if (this.auth.user()) void this.load(); });
    inject(DestroyRef).onDestroy(() => this.stop.forEach((stop) => stop()));
  }

  private async load() {
    try {
      this.orders.set(await this.api.orders());
      this.orders().filter((o) => o.status !== 'DELIVERED').forEach((o) => this.follow(o.id));
    } catch { this.message.set('Your orders could not be loaded. Reload the page.'); }
  }

  /** Redis -> API -> this page, without refreshing. */
  private follow(id: string) {
    if (this.stop.has(id)) return;
    this.stop.set(id, this.api.track(id, (change) =>
      this.orders.update((all) => all.map((o) => (o.id === id ? { ...o, ...change } : o)))));
  }

  async search(text: string) {
    this.message.set('');
    try {
      this.places.set(await this.api.searchAddress(text));
      if (!this.places().length) this.message.set('No address found. Try the street and the city.');
    } catch { this.message.set('Address search is still starting. Try again in a minute.'); }
  }

  async order(place: Place) {
    try {
      const created = await this.api.createOrder({ storeId: this.store()!, item: this.item()!, lat: place.lat, lon: place.lon });
      this.orders.update((all) => [created, ...all]);
      this.follow(created.id);
      this.item.set(null);
      this.places.set([]);
      this.message.set('Order placed. This page updates by itself.');
      void this.router.navigateByUrl('/orders');
    } catch { this.message.set('The order was not placed. Try again.'); }
  }

  async photo(order: Order) {
    try { window.open((await this.api.photoUrl(order.id)).url, '_blank', 'noopener'); }
    catch { this.message.set('This order has no delivery photo.'); }
  }
}
