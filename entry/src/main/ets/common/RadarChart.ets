import { AppStore, store } from '../model/Store';
import { McRadarAxis, McRadarData } from '../model/Types';
import { McPalette, withAlpha } from './Theme';

@ComponentV2
export struct RadarChart {
  @Param radar: McRadarData = { axes: [], note: '', accent: '#0A59F7' };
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
    const axes = this.radar.axes;
    const count = axes.length;
    if (count < 3) {
      return;
    }
    const ctx = this.ctx;
    const width = ctx.width > 0 ? ctx.width : 240;
    const height = ctx.height > 0 ? ctx.height : 206;
    const cx = width / 2;
    const cy = height / 2;
    const radius = Math.min(width, height) * 0.31;
    ctx.clearRect(0, 0, width, height);
    const p = this.s.themePalette();

    for (let ring = 1; ring <= 4; ring++) {
      const r = radius * (ring / 4);
      ctx.beginPath();
      for (let i = 0; i < count; i++) {
        const angle = -Math.PI / 2 + i * (Math.PI * 2 / count);
        const x = cx + Math.cos(angle) * r;
        const y = cy + Math.sin(angle) * r;
        if (i === 0) {
          ctx.moveTo(x, y);
        } else {
          ctx.lineTo(x, y);
        }
      }
      ctx.closePath();
      ctx.strokeStyle = withAlpha(p.line, ring === 4 ? 0.55 : 0.28);
      ctx.lineWidth = 1;
      ctx.stroke();
    }

    for (let i = 0; i < count; i++) {
      const angle = -Math.PI / 2 + i * (Math.PI * 2 / count);
      ctx.beginPath();
      ctx.moveTo(cx, cy);
      ctx.lineTo(cx + Math.cos(angle) * radius, cy + Math.sin(angle) * radius);
      ctx.strokeStyle = withAlpha(p.line, 0.3);
      ctx.lineWidth = 1;
      ctx.stroke();
    }

    ctx.beginPath();
    for (let i = 0; i < count; i++) {
      const angle = -Math.PI / 2 + i * (Math.PI * 2 / count);
      const v = Math.max(0, Math.min(100, axes[i].value)) / 100;
      const x = cx + Math.cos(angle) * radius * v;
      const y = cy + Math.sin(angle) * radius * v;
      if (i === 0) {
        ctx.moveTo(x, y);
      } else {
        ctx.lineTo(x, y);
      }
    }
    ctx.closePath();
    ctx.globalAlpha = 0.22;
    ctx.fillStyle = this.radar.accent.length > 0 ? this.radar.accent : p.accent;
    ctx.fill();
    ctx.globalAlpha = 1;
    ctx.strokeStyle = this.radar.accent.length > 0 ? this.radar.accent : p.accent;
    ctx.lineWidth = 2;
    ctx.stroke();

    for (let i = 0; i < count; i++) {
      const angle = -Math.PI / 2 + i * (Math.PI * 2 / count);
      const v = Math.max(0, Math.min(100, axes[i].value)) / 100;
      const px = cx + Math.cos(angle) * radius * v;
      const py = cy + Math.sin(angle) * radius * v;
      ctx.beginPath();
      ctx.arc(px, py, 3, 0, Math.PI * 2);
      ctx.fillStyle = p.card;
      ctx.fill();
      ctx.strokeStyle = this.radar.accent.length > 0 ? this.radar.accent : p.accent;
      ctx.lineWidth = 1.5;
      ctx.stroke();
    }

    ctx.font = '10vp sans-serif';
    ctx.fillStyle = p.inkSoft;
    for (let i = 0; i < count; i++) {
      const angle = -Math.PI / 2 + i * (Math.PI * 2 / count);
      const lr = radius + 22;
      const lx = cx + Math.cos(angle) * lr;
      const ly = cy + Math.sin(angle) * lr;
      const cosValue = Math.cos(angle);
      if (cosValue > 0.25) {
        ctx.textAlign = 'left';
      } else if (cosValue < -0.25) {
        ctx.textAlign = 'right';
      } else {
        ctx.textAlign = 'center';
      }
      ctx.textBaseline = 'middle';
      ctx.fillText(axes[i].label, lx, ly);
    }
  }

  build() {
    Column({ space: 8 }) {
      Canvas(this.ctx)
        .width('100%')
        .height(206)
        .onReady(() => {
          this.onReadyDraw();
        })
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.radar.axes, (item: McRadarAxis) => {
          Row({ space: 4 }) {
            Text(item.label)
              .fontSize(9.5)
              .fontColor(this.p().muted)
            Blank()
            Text(item.raw)
              .fontSize(10.5)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.p().ink)
            Text(`${item.value}`)
              .fontSize(9)
              .fontColor(this.p().accent)
              .padding({ left: 4, right: 4, top: 1, bottom: 1 })
              .backgroundColor(this.p().accentSoft)
              .borderRadius(5)
          }
          .width('50%')
          .padding({ left: 4, right: 8, top: 3, bottom: 3 })
        }, (item: McRadarAxis) => `${item.key}-${item.value}-${item.raw}`)
      }
      .width('100%')
      Text(this.radar.note)
        .fontSize(8.5)
        .fontColor(this.p().muted)
        .width('100%')
        .textAlign(TextAlign.Center)
    }
    .width('100%')
  }

  private p(): McPalette {
    return this.s.themePalette();
  }
}
