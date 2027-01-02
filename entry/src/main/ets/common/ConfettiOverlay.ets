import { AppStore, store } from '../model/Store';
import { McPalette, withAlpha } from './Theme';

@ComponentV2
export struct ConfettiOverlay {
  @Param trigger: number = 0;
  @Local s: AppStore = store();
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private canvasContext: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private timer: number = -1;
  private startAt: number = 0;

  private p(): McPalette {
    return this.s.themePalette();
  }

  aboutToAppear(): void {
    this.start();
  }

  aboutToDisappear(): void {
    this.stop();
  }

  @Monitor('trigger')
  onTriggerChanged(): void {
    this.start();
  }

  private stop(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  private start(): void {
    this.stop();
    if (this.trigger <= 0) {
      return;
    }
    if (this.s.reduceMotion) {
      this.s.celebration = 0;
      return;
    }
    this.startAt = Date.now();
    this.timer = setInterval(() => {
      const progress = (Date.now() - this.startAt) / 950;
      if (progress >= 1) {
        this.draw(1);
        this.stop();
        this.s.celebration = 0;
        return;
      }
      this.draw(progress);
    }, 16);
  }

  private draw(progress: number): void {
    const w = this.canvasContext.width > 0 ? this.canvasContext.width : 360;
    const h = this.canvasContext.height > 0 ? this.canvasContext.height : 780;
    this.canvasContext.clearRect(0, 0, w, h);
    if (progress <= 0 || progress >= 1) {
      return;
    }
    const colors: string[] = [
      this.p().accent,
      this.p().warning,
      this.p().info,
      this.p().danger,
      this.p().success,
    ];
    const cx = w / 2;
    const cy = h * 0.4;
    const count = 32;
    const base = Math.min(w, h);
    for (let i = 0; i < count; i++) {
      const angle = -Math.PI + i * (Math.PI / (count - 1));
      const speed = base * (0.34 + (i % 4) * 0.11);
      const px = cx + Math.cos(angle) * speed * progress;
      const py = cy + Math.sin(angle) * speed * progress + base * 0.52 * progress * progress;
      const alpha = Math.max(0, 1 - progress * 0.65);
      this.canvasContext.save();
      this.canvasContext.translate(px, py);
      this.canvasContext.rotate((i * 47 + progress * 260) * Math.PI / 180);
      this.canvasContext.fillStyle = withAlpha(colors[i % colors.length], alpha);
      this.canvasContext.fillRect(-4, -7, 8, 14);
      this.canvasContext.restore();
    }
  }

  build() {
    Canvas(this.canvasContext)
      .width('100%')
      .height('100%')
      .hitTestBehavior(HitTestMode.None)
      .onReady(() => {
        this.start();
      })
  }
}
