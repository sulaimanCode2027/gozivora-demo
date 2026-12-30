import { Component, effect, inject, signal } from '@angular/core';
import { Api, Auth, Order, Shell, Status, mapLink, statusLabel } from '@gozivora/shared';

@Component({
  selector: 'gz-root',
  imports: [Shell],
  template: `
    <gz-shell title="Rider">
      <h1>Deliveries</h1>
      @if (!auth.user()) {
        <p>Sign in with your rider account.</p>
      } @else if (!auth.roles().includes('RIDER')) {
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
                @if (o.status === 'ACCEPTED') { <button (click)="setStatus(o, 'PICKED_UP')">Pick up</button> }
                @if (o.status === 'PICKED_UP') {
                  <button (click)="share(o)">{{ sharing() === o.id ? 'Stop sharing location' : 'Share my location' }}</button>
                  <label class="button">Deliver with photo
                    <input #file type="file" accept="image/jpeg,image/png,image/webp" capture="environment" (change)="deliver(o, file.files)" />
                  </label>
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
  protected readonly sharing = signal('');
  private watch = 0;

  constructor() {
    effect(() => { if (this.auth.roles().includes('RIDER')) void this.load(); });
  }

  load = () => this.run(async () => this.orders.set(await this.api.orders()));

  setStatus = (o: Order, value: Status) => this.run(async () => this.replace(await this.api.setStatus(o.id, value)));

  /** Sends the phone position to the API each time it changes. The customer sees it live. */
  share(o: Order) {
    navigator.geolocation.clearWatch(this.watch);
    if (this.sharing() === o.id) return this.sharing.set('');
    this.sharing.set(o.id);
    this.watch = navigator.geolocation.watchPosition(
      ({ coords }) => this.run(async () => this.replace(await this.api.sendLocation(o.id, coords.latitude, coords.longitude))),
      () => { this.sharing.set(''); this.message.set('Allow location access in the browser to share your position.'); },
      { enableHighAccuracy: true });
  }

  deliver = (o: Order, files: FileList | null) => this.run(async () => {
    if (!files?.length) return;
    if (this.sharing() === o.id) this.share(o);
    this.replace(await this.api.uploadPhoto(o.id, files[0]));
  });

  private replace = (order: Order) => this.orders.update((all) => all.map((o) => (o.id === order.id ? order : o)));

  private async run(action: () => Promise<void>) {
    this.message.set('');
    try { await action(); } catch { this.message.set('That did not work. Try again.'); }
  }
}
