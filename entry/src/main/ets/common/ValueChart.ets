import { AppStore, store } from '../model/Store';
import { McCareerSeason } from '../model/Types';
import { McPalette, withAlpha } from './Theme';
import { euroText, seasonShort } from './CareerFormat';

@ComponentV2
export struct ValueChart {
  @Param seasons: McCareerSeason[] = [];
  @Param signature: string = '';
  @Local s: AppStore = store();
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;

  onReadyDraw(): void {
    this.ready = true;
    this.draw();
  }

  @Monitor('signature')
  onSignatureChanged(): void {
    this.draw();
  }

  @Monitor('s.theme', 's.appearanceMode', 's.systemDark', 's.accentMode', 's.accentHex')
  onThemeChanged(): void {
    this.draw();
  }

  private draw(): void {
    if (!this.ready) {
      return;
    }
    const rows = this.seasons;
    if (rows.length < 2) {
      return;
    }
    const ctx = this.ctx;
    const width = ctx.width > 0 ? ctx.width : 300;
    const height = ctx.height > 0 ? ctx.height : 148;
    ctx.clearRect(0, 0, width, height);
    const p = this.s.themePalette();
    const en = this.s.resolvedLang() === 'en';
    let maxValue = 0;
    for (let i = 0; i < rows.length; i++) {
      const v = rows[i].value ?? 0;
      if (v > maxValue) {
        maxValue = v;
      }
    }
    if (maxValue <= 0) {
      return;
    }
    const left = 48;
    const right = 12;
    const top = 12;
    const bottom = 24;
    const plotW = width - left - right;
    const plotH = height - top - bottom;
    const stepX = rows.length > 1 ? plotW / (rows.length - 1) : 0;

    for (let g = 0; g <= 2; g++) {
      const y = top + plotH * (g / 2);
      ctx.beginPath();
      ctx.moveTo(left, y);
      ctx.lineTo(width - right, y);
      ctx.strokeStyle = withAlpha(p.line, g === 2 ? 0.55 : 0.25);
      ctx.lineWidth = 1;
      ctx.stroke();
      ctx.font = '9vp sans-serif';
      ctx.fillStyle = p.muted;
      ctx.textAlign = 'right';
      ctx.textBaseline = 'middle';
      ctx.fillText(euroText(maxValue * (1 - g / 2), en), left - 5, y);
    }

    ctx.beginPath();
    let started = false;
    for (let i = 0; i < rows.length; i++) {
      const v = rows[i].value ?? 0;
      if (v <= 0) {
        started = false;
        continue;
      }
      const x = left + stepX * i;
      const y = top + plotH * (1 - v / (maxValue * 1.08));
      if (!started) {
        ctx.moveTo(x, y);
        started = true;
      } else {
        ctx.lineTo(x, y);
      }
    }
    ctx.strokeStyle = p.accent;
    ctx.lineWidth = 2;
    ctx.stroke();

    ctx.font = '9vp sans-serif';
    for (let i = 0; i < rows.length; i++) {
      const v = rows[i].value ?? 0;
      const x = left + stepX * i;
      if (v > 0) {
        const y = top + plotH * (1 - v / (maxValue * 1.08));
        ctx.beginPath();
        ctx.arc(x, y, 3, 0, Math.PI * 2);
        ctx.fillStyle = p.card;
        ctx.fill();
        ctx.strokeStyle = p.accent;
        ctx.lineWidth = 1.6;
        ctx.stroke();
      }
      if (rows.length > 8 && i % 2 === 1 && i !== rows.length - 1) {
        continue;
      }
      ctx.fillStyle = p.muted;
      ctx.textAlign = 'center';
      ctx.textBaseline = 'top';
      ctx.fillText(seasonShort(rows[i].season ?? ''), x, height - bottom + 7);
    }
  }

  private p(): McPalette {
    return this.s.themePalette();
  }

  build() {
    Column() {
      Canvas(this.ctx)
        .width('100%')
        .height(148)
        .onReady(() => {
          this.onReadyDraw();
        })
    }
    .width('100%')
  }
}
