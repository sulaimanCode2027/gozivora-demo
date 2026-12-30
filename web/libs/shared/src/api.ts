import { HttpClient } from '@angular/common/http';
import { Injectable, PLATFORM_ID, inject } from '@angular/core';
import { isPlatformServer } from '@angular/common';
import { firstValueFrom } from 'rxjs';
import { Auth } from './auth';
import { publicUrls } from './config';

export type Status = 'NEW' | 'ACCEPTED' | 'PICKED_UP' | 'DELIVERED';
export interface Store { id: string; name: string; country: string; city: string; items: string[] }
export interface Order {
  id: string; country: string; store: string; item: string; customer: string;
  status: Status; lat: number; lon: number; createdAt: string;
}
export interface Place { label: string; lat: number; lon: number }

interface PhotonResult {
  features: { geometry: { coordinates: [number, number] }; properties: Record<string, string | undefined> }[];
}

@Injectable({ providedIn: 'root' })
export class Api {
  private readonly http = inject(HttpClient);
  private readonly auth = inject(Auth);
  /** During server rendering the API is called over the private Docker network. */
  private readonly base = isPlatformServer(inject(PLATFORM_ID))
    ? (process.env['API_INTERNAL_URL'] ?? 'http://localhost:8080')
    : publicUrls().api;

  stores = () => this.http.get<Store[]>(`${this.base}/api/public/stores`);

  async searchAddress(q: string): Promise<Place[]> {
    const result = await firstValueFrom(
      this.http.get<PhotonResult>(`${this.base}/api/public/geo/search`, { params: { q } }));
    return result.features.map((f) => ({
      label: [f.properties['name'], f.properties['street'], f.properties['city'], f.properties['country']]
        .filter((x, i, all) => x && all.indexOf(x) === i).join(', '),
      lon: f.geometry.coordinates[0],
      lat: f.geometry.coordinates[1],
    }));
  }

  orders = () => this.call<Order[]>('GET', '');
  createOrder = (body: { storeId: string; item: string; lat: number; lon: number }) =>
    this.call<Order>('POST', '', body);
  setStatus = (id: string, value: Status) => this.call<Order>('PATCH', `/${id}/status?value=${value}`);
  sendLocation = (id: string, lat: number, lon: number) =>
    this.call<Order>('POST', `/${id}/location`, { lat, lon });
  photoUrl = (id: string) => this.call<{ url: string }>('GET', `/${id}/photo`);
  uploadPhoto(id: string, file: File) {
    const form = new FormData();
    form.append('file', file);
    return this.call<Order>('POST', `/${id}/photo`, form);
  }

  /** Live updates (Server-Sent Events). Call the returned function to stop listening. */
  track(id: string, onUpdate: (change: Pick<Order, 'status' | 'lat' | 'lon'>) => void): () => void {
    const source = new EventSource(`${this.base}/api/orders/${id}/events`);
    source.onmessage = (event) => onUpdate(JSON.parse(event.data));
    return () => source.close();
  }

  private async call<T>(method: string, path: string, body?: unknown): Promise<T> {
    const headers = { Authorization: `Bearer ${await this.auth.token()}` };
    return firstValueFrom(this.http.request<T>(method, `${this.base}/api/orders${path}`, { body, headers }));
  }
}
