import lottie, { AnimationItem } from '@ohos/lottie';
import { AppStore, store } from '../model/Store';

let lottieSeq: number = 0;

@ComponentV2
export struct McLottie {
  @Param lottiePath: string = '';
  @Param lottieSize: number = 64;
  @Param lottieLoop: boolean = true;
  @Local s: AppStore = store();
  private renderingSettings: RenderingContextSettings = new RenderingContextSettings(true);
  private canvasContext: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.renderingSettings);
  private animateItem: AnimationItem | undefined = undefined;
  private animateName: string = '';
  private started: boolean = false;

  aboutToAppear(): void {
    lottieSeq += 1;
    this.animateName = `mc_lottie_${lottieSeq}`;
  }

  aboutToDisappear(): void {
    if (this.animateName.length > 0) {
      try {
        lottie.destroy(this.animateName);
      } catch (error) {
        console.warn(`lottie destroy failed: ${this.animateName}`);
      }
    }
    this.animateItem = undefined;
  }

  private startAnimation(): void {
    if (this.started || this.lottiePath.length === 0 || this.s.reduceMotion) {
      return;
    }
    this.started = true;
    this.canvasContext.imageSmoothingEnabled = true;
    this.canvasContext.imageSmoothingQuality = 'medium';
    this.animateItem = lottie.loadAnimation({
      container: this.canvasContext,
      renderer: 'canvas',
      loop: this.lottieLoop,
      autoplay: true,
      name: this.animateName,
      contentMode: 'Contain',
      path: this.lottiePath,
    });
  }

  build() {
    Canvas(this.canvasContext)
      .width(this.lottieSize)
      .height(this.lottieSize)
      .backgroundColor(Color.Transparent)
      .onReady(() => {
        this.startAnimation();
      })
  }
}
