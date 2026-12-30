import { Component, effect, inject, signal } from '@angular/core';
import { Api, Auth, Order, Shell, Status, mapLink, statusLabel } from '@gozivora/shared';

@Component({
  selector: 'gz-root',
  imports: [Shell],
  template: `
    <gz-shell title="Admin">
      <h1>All orders</h1>
      @if (!auth.user()) {
        <p>Sign in with an administrator account.</p>
      } @else if (!auth.roles().includes('ADMIN')) {
        <p class="notice">Your account does not have access to this page.</p>
      } @else {
        <button class="quiet" (click)="load()">Refresh</button>
        @if (message()) { <p class="notice" role="status">{{ message() }}</p> }
        <div class="list">
          @for (o of orders(); track o.id) {
            <article class="card">
              <div class="row between">
                <h2>{{ o.item }}, {{ o.store }}</h2>
                <span class="status {{ o.status }}">{{ label[o.status] }}</span>
              </div>
              <p class="muted">{{ o.customer }}, {{ o.country }}, <a [href]="map(o)" target="_blank" rel="noopener">map</a></p>
              <div class="row">
                @for (s of statuses; track s) {
                  <button class="quiet" [disabled]="o.status === s" (click)="setStatus(o, s)">{{ label[s] }}</button>
                }
              </div>
            </article>
          } @empty { <p class="muted">No orders yet.</p> }
        </div>
      }
    </gz-shell>
  `,
})
export class App {
  protected readonly auth = inject(Auth);
  private readonly api = inject(Api);
  protected readonly orders = signal<Order[]>([]);
  protected readonly message = signal('');
  protected readonly label = statusLabel;
  protected readonly map = mapLink;
  protected readonly statuses: Status[] = ['NEW', 'ACCEPTED', 'PICKED_UP', 'DELIVERED'];

  constructor() {
    effect(() => { if (this.auth.roles().includes('ADMIN')) void this.load(); });
  }

  load = () => this.run(async () => this.orders.set(await this.api.orders()));

  setStatus = (o: Order, value: Status) => this.run(async () => this.replace(await this.api.setStatus(o.id, value)));

  private replace = (order: Order) => this.orders.update((all) => all.map((o) => (o.id === order.id ? order : o)));

  private async run(action: () => Promise<void>) {
    this.message.set('');
    try { await action(); } catch { this.message.set('That did not work. Try again.'); }
  }
}
