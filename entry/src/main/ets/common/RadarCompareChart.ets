import { AppStore, store } from '../model/Store';
import { McRadarAxis, McRadarData } from '../model/Types';
import { McPalette, withAlpha } from './Theme';
import { t } from './I18n';

@ComponentV2
export struct RadarCompareChart {
  @Param radarA: McRadarData = { axes: [], note: '', accent: '#0A59F7' };
  @Param radarB: McRadarData = { axes: [], note: '', accent: '#E07A2D' };
  @Param labelA: string = '';
  @Param labelB: string = '';
  @Param mode: string = 'overlay';
  @Param signature: string = '';
  @Local s: AppStore = store();
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;

  private colorA(): string {
    return this.radarA.accent.length > 0 ? this.radarA.accent : this.s.themePalette().accent;
  }

  private colorB(): string {
    return this.s.themePalette().warning;
  }

  private p(): McPalette {
    return this.s.themePalette();
  }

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
    const axesA = this.radarA.axes;
    const axesB = this.radarB.axes;
    if (axesA.length < 3 || axesB.length < 3) {
      return;
    }
    if (this.mode === 'diff') {
      this.drawDiff(axesA, axesB);
    } else {
      this.drawOverlay(axesA, axesB);
    }
  }

  private drawOverlay(axesA: McRadarAxis[], axesB: McRadarAxis[]): void {
    const ctx = this.ctx;
    const width = ctx.width > 0 ? ctx.width : 320;
    const height = ctx.height > 0 ? ctx.height : 220;
    const cx = width / 2;
    const cy = height / 2;
    const radius = Math.min(width, height) * 0.31;
    const count = axesA.length;
    const p = this.p();
    ctx.clearRect(0, 0, width, height);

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
      ctx.strokeStyle = withAlpha(p.line, ring === 4 ? 0.55 : 0.25);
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

    this.polygon(axesA, cx, cy, radius, this.colorA(), true);
    if (axesB.length >= 3) {
      this.polygon(axesB, cx, cy, radius, this.colorB(), true);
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
      ctx.fillText(axesA[i].label, lx, ly);
    }
  }

  private polygon(axes: McRadarAxis[], cx: number, cy: number, radius: number, color: string, fill: boolean): void {
    const ctx = this.ctx;
    const count = axes.length;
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
    if (fill) {
      ctx.globalAlpha = 0.18;
      ctx.fillStyle = color;
      ctx.fill();
      ctx.globalAlpha = 1;
    }
    ctx.strokeStyle = color;
    ctx.lineWidth = 2;
    ctx.stroke();
    for (let i = 0; i < count; i++) {
      const angle = -Math.PI / 2 + i * (Math.PI * 2 / count);
      const v = Math.max(0, Math.min(100, axes[i].value)) / 100;
      const px = cx + Math.cos(angle) * radius * v;
      const py = cy + Math.sin(angle) * radius * v;
      ctx.beginPath();
      ctx.arc(px, py, 2.6, 0, Math.PI * 2);
      ctx.fillStyle = this.p().card;
      ctx.fill();
      ctx.strokeStyle = color;
      ctx.lineWidth = 1.5;
      ctx.stroke();
    }
  }

  private drawDiff(axesA: McRadarAxis[], axesB: McRadarAxis[]): void {
    const ctx = this.ctx;
    const width = ctx.width > 0 ? ctx.width : 320;
    const height = ctx.height > 0 ? ctx.height : 220;
    const p = this.p();
    ctx.clearRect(0, 0, width, height);
    const count = Math.min(axesA.length, axesB.length);
    if (count === 0) {
      return;
    }
    const left = 8;
    const centerX = width * 0.56;
    const halfWidth = width * 0.3;
    const top = 14;
    const rowH = (height - 28) / count;

    ctx.beginPath();
    ctx.moveTo(centerX, top - 4);
    ctx.lineTo(centerX, height - 12);
    ctx.strokeStyle = withAlpha(p.line, 0.6);
    ctx.lineWidth = 1;
    ctx.stroke();

    for (let i = 0; i < count; i++) {
      const a = axesA[i];
      const b = axesB[i];
      const delta = a.value - b.value;
      const y = top + rowH * i + rowH / 2;
      ctx.font = '10vp sans-serif';
      ctx.fillStyle = p.inkSoft;
      ctx.textAlign = 'left';
      ctx.textBaseline = 'middle';
      ctx.fillText(a.label, left, y);
      const barLen = Math.abs(delta) / 100 * halfWidth;
      const barColor = delta >= 0 ? this.colorA() : p.info;
      ctx.fillStyle = barColor;
      ctx.globalAlpha = 0.85;
      if (delta >= 0) {
        ctx.fillRect(centerX, y - 5, Math.max(2, barLen), 10);
      } else {
        ctx.fillRect(centerX - Math.max(2, barLen), y - 5, Math.max(2, barLen), 10);
      }
      ctx.globalAlpha = 1;
      ctx.fillStyle = delta >= 0 ? this.colorA() : p.info;
      ctx.textAlign = 'left';
      ctx.fillText(`${delta >= 0 ? '+' : ''}${delta}`, centerX + halfWidth + 10, y);
    }
  }

  private deltaOf(a: McRadarAxis, b: McRadarAxis): string {
    const delta = a.value - b.value;
    return `${delta >= 0 ? '+' : ''}${delta}`;
  }

  build() {
    Column({ space: 8 }) {
      Row({ space: 12 }) {
        Row({ space: 4 }) {
          Column()
            .width(10)
            .height(10)
            .borderRadius(5)
            .backgroundColor(this.colorA())
          Text(this.labelA.length > 0 ? this.labelA : t('A', 'A'))
            .fontSize(9.5)
            .fontColor(this.p().ink)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .constraintSize({ maxWidth: 110 })
        }
        Row({ space: 4 }) {
          Column()
            .width(10)
            .height(10)
            .borderRadius(5)
            .backgroundColor(this.colorB())
          Text(this.labelB.length > 0 ? this.labelB : t('B', 'B'))
            .fontSize(9.5)
            .fontColor(this.p().ink)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .constraintSize({ maxWidth: 110 })
        }
        Blank()
        Text(this.mode === 'diff' ? t('A 为正 · B 为负', 'A positive · B negative') : t('百分位 0–100', 'Percentile 0–100'))
          .fontSize(8.5)
          .fontColor(this.p().muted)
      }
      .width('100%')
      Canvas(this.ctx)
        .width('100%')
        .height(220)
        .onReady(() => {
          this.onReadyDraw();
        })
      Row({ space: 6 }) {
        Text(t('维度', 'Axis'))
          .fontSize(8.5)
          .fontColor(this.p().muted)
          .width(48)
        Text(this.labelA.length > 0 ? this.labelA : 'A')
          .fontSize(8.5)
          .fontColor(this.colorA())
          .layoutWeight(1)
          .textAlign(TextAlign.End)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.labelB.length > 0 ? this.labelB : 'B')
          .fontSize(8.5)
          .fontColor(this.colorB())
          .layoutWeight(1)
          .textAlign(TextAlign.End)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(t('差值', 'Δ'))
          .fontSize(8.5)
          .fontColor(this.p().muted)
          .width(40)
          .textAlign(TextAlign.End)
      }
      .width('100%')
      ForEach(this.radarA.axes, (axis: McRadarAxis, index: number) => {
        Row({ space: 6 }) {
          Text(axis.label)
            .fontSize(9.5)
            .fontColor(this.p().inkSoft)
            .width(48)
          Text(axis.raw)
            .fontSize(9.5)
            .fontColor(this.p().ink)
            .layoutWeight(1)
            .textAlign(TextAlign.End)
          Text(index < this.radarB.axes.length ? this.radarB.axes[index].raw : '—')
            .fontSize(9.5)
            .fontColor(this.p().ink)
            .layoutWeight(1)
            .textAlign(TextAlign.End)
          Text(index < this.radarB.axes.length ? this.deltaOf(axis, this.radarB.axes[index]) : '—')
            .fontSize(9.5)
            .fontWeight(FontWeight.Medium)
            .fontColor(index < this.radarB.axes.length && axis.value >= this.radarB.axes[index].value
              ? this.colorA() : this.p().info)
            .width(40)
            .textAlign(TextAlign.End)
        }
        .width('100%')
        .padding({ top: 3, bottom: 3 })
      }, (axis: McRadarAxis, index: number) => `${axis.key}-${index}-${axis.raw}`)
      if (this.radarA.note.length > 0) {
        Text(this.radarA.note)
          .fontSize(8.5)
          .fontColor(this.p().muted)
          .width('100%')
          .textAlign(TextAlign.Center)
      }
    }
    .width('100%')
  }
}
