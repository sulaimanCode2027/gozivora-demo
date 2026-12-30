import { Component } from '@angular/core';
import { RouterOutlet } from '@angular/router';

@Component({ selector: 'gz-root', imports: [RouterOutlet], template: '<router-outlet />' })
export class App {}
