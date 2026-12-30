import { Component } from '@angular/core';
import { RouterLink } from '@angular/router';
import { Shell } from '@gozivora/shared';

@Component({
  imports: [Shell, RouterLink],
  template: `
    <gz-shell title="Partners">
      <a menu routerLink="/dashboard">Dashboard</a>
      <h1>Sell with GoZivora</h1>
      <p>Receive orders, accept them and hand them to a rider. All from one page.</p>
      <p><a routerLink="/dashboard">Open the dashboard</a></p>
    </gz-shell>
  `,
})
export class Landing {}
