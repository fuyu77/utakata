import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import TankaImageController from '../../../app/assets/javascripts/controllers/tanka_image_controller';
import { startStimulus } from '../helpers/stimulus';

function createCanvasContext() {
  return {
    fillRect: vi.fn(),
    fillText: vi.fn(),
    measureText: vi.fn(() => ({ width: 100 })),
    restore: vi.fn(),
    rotate: vi.fn(),
    save: vi.fn(),
    scale: vi.fn(),
    translate: vi.fn(),
  };
}

describe('TankaImageController', () => {
  let application;
  let canvas;
  let context;
  let controller;

  beforeEach(async () => {
    context = createCanvasContext();
    vi.spyOn(HTMLCanvasElement.prototype, 'getContext').mockImplementation(
      function getContext() {
        context.canvas = this;
        return context;
      },
    );
    vi.spyOn(HTMLCanvasElement.prototype, 'toBlob').mockImplementation(
      (callback) => callback(new Blob(['image'], { type: 'image/png' })),
    );
    Object.defineProperty(window, 'matchMedia', {
      configurable: true,
      value: vi.fn(() => ({ matches: false })),
    });
    Object.defineProperty(navigator, 'canShare', {
      configurable: true,
      value: vi.fn(() => false),
    });
    Object.defineProperty(navigator, 'share', {
      configurable: true,
      value: vi.fn(),
    });
    Object.defineProperty(URL, 'createObjectURL', {
      configurable: true,
      value: vi.fn(() => 'blob:image'),
    });
    Object.defineProperty(URL, 'revokeObjectURL', {
      configurable: true,
      value: vi.fn(),
    });

    document.body.innerHTML = `
      <div
        id="tanka-image"
        data-controller="tanka-image"
        data-tanka-image-author-name-value="詠み人"
        data-tanka-image-tanka-text-value="春の歌"
        data-tanka-image-url-value="https://example.com/posts/1"
      >
        <input data-tanka-image-target="backgroundColor" value="#ffffff">
        <input data-tanka-image-target="textColor" value="#20242a">
        <select data-tanka-image-target="preset">
          <option value="sora">空</option>
          <option value="unknown">不明</option>
        </select>
        <input data-tanka-image-target="author" type="checkbox" checked>
        <canvas data-tanka-image-target="canvas" width="1080" height="1440"></canvas>
      </div>
    `;
    document
      .querySelector('#tanka-image')
      .setAttribute(
        'data-tanka-image-tanka-value',
        '春A\n<ruby>霞<rt>かすみ</rt></ruby><span class="tate">12</span>',
      );

    ({ application, controller } = await startStimulus(
      'tanka-image',
      TankaImageController,
    ));
    canvas = controller.canvasTarget;
  });

  afterEach(() => {
    application.stop();
    vi.useRealTimers();
    vi.restoreAllMocks();
  });

  describe('connect', () => {
    it('接続時に背景・短歌・作者をキャンバスへ描画する', () => {
      expect(context.fillRect).toHaveBeenCalledWith(0, 0, 1080, 1440);
      expect(context.fillText).toHaveBeenCalledWith(
        '春',
        expect.any(Number),
        expect.any(Number),
      );
      expect(context.fillText).toHaveBeenCalledWith(
        '詠',
        180,
        expect.any(Number),
      );
      expect(context.rotate).toHaveBeenCalledWith(Math.PI / 2);
      expect(context.scale).toHaveBeenCalled();
    });
  });

  describe('selectPreset', () => {
    it('「空」の配色で再描画する', () => {
      const render = vi.spyOn(controller, 'render');

      controller.presetTarget.value = 'sora';
      controller.selectPreset();
      expect(controller.backgroundColorTarget.value).toBe('#e8f4fb');
      expect(controller.textColorTarget.value).toBe('#163547');

      expect(render).toHaveBeenCalledOnce();
    });

    it('不明な値なら「空」の配色から白背景と標準文字色に戻す', () => {
      controller.presetTarget.value = 'sora';
      controller.selectPreset();
      const render = vi.spyOn(controller, 'render');

      controller.presetTarget.value = 'unknown';
      controller.selectPreset();
      expect(controller.backgroundColorTarget.value).toBe('#ffffff');
      expect(controller.textColorTarget.value).toBe('#20242a');
      expect(render).toHaveBeenCalledOnce();
    });
  });

  describe('parseTanka', () => {
    it('短歌のHTMLを描画単位へ変換する', () => {
      controller.tankaValue =
        '春\n<ruby>霞<rp>(</rp><rt>かすみ</rt><rp>)</rp></ruby><span class="tate">12</span><em>秋</em><!-- 無視 -->';

      expect(controller.parseTanka()).toEqual([
        { type: 'character', text: '春', rowSpan: 1 },
        { type: 'newline', text: '\n', rowSpan: 0 },
        { type: 'ruby', text: '霞', ruby: 'かすみ', rowSpan: 1 },
        { type: 'upright', text: '12', rowSpan: 1 },
        { type: 'character', text: '秋', rowSpan: 1 },
      ]);
    });
  });

  describe('maxRowsWithoutWrapping', () => {
    it('空なら1行として扱う', () => {
      expect(controller.maxRowsWithoutWrapping([])).toBe(1);
    });

    it('改行で区切った列のうち最も長い列の行数を返す', () => {
      expect(
        controller.maxRowsWithoutWrapping([
          { type: 'character', rowSpan: 2 },
          { type: 'newline', rowSpan: 0 },
          { type: 'character', rowSpan: 4 },
        ]),
      ).toBe(4);
    });
  });

  describe('calculateFontSize', () => {
    it('空なら上限58、100行なら下限38に収める', () => {
      expect(controller.calculateFontSize(context, [], 100, 1.08)).toBe(58);
      expect(
        controller.calculateFontSize(
          context,
          [{ type: 'character', rowSpan: 100 }],
          100,
          1.08,
        ),
      ).toBe(38);
    });
  });

  describe('drawTanka', () => {
    it('描画対象が空ならエラーにする', () => {
      vi.spyOn(controller, 'parseTanka').mockReturnValue([]);

      expect(() => controller.drawTanka(context)).toThrow(
        '短歌に描画可能な内容がありません',
      );
    });
  });

  describe('drawVerticalCharacter', () => {
    beforeEach(() => vi.clearAllMocks());

    it('漢字は回転せず指定位置に描く', () => {
      controller.drawVerticalCharacter(context, '春', 10, 20);
      expect(context.fillText).toHaveBeenCalledWith('春', 10, 20);

      expect(context.rotate).not.toHaveBeenCalled();
    });

    it('半角英字は90度回転して描く', () => {
      controller.drawVerticalCharacter(context, 'A', 30, 40);
      expect(context.translate).toHaveBeenCalledWith(30, 40);
      expect(context.rotate).toHaveBeenCalledWith(Math.PI / 2);
      expect(context.fillText).toHaveBeenCalledWith('A', 0, 0);
    });
  });

  describe('isSidewaysCharacter', () => {
    it('半角数字は横倒しにし、漢字はそのままにする', () => {
      expect(controller.isSidewaysCharacter('9')).toBe(true);
      expect(controller.isSidewaysCharacter('春')).toBe(false);
    });
  });

  describe('drawUpright', () => {
    beforeEach(() => vi.clearAllMocks());

    it('幅100の縦中横を40に縮める', () => {
      context.measureText.mockReturnValue({ width: 100 });
      controller.drawUpright(context, '12', 50, 60, 40);
      expect(context.scale).toHaveBeenCalledWith(0.4, 1);
      expect(context.fillText).toHaveBeenCalledWith('12', 0, 0);
    });
  });

  describe('drawRuby', () => {
    it('本文を縦に並べて読みを添える', () => {
      const draw = vi.spyOn(controller, 'drawVerticalCharacter');

      controller.drawRuby(
        context,
        { text: '春日', ruby: 'かすが' },
        100,
        200,
        40,
        44,
      );
      expect(draw).toHaveBeenCalledWith(context, '春', 100, 200);
      expect(draw).toHaveBeenCalledWith(context, '日', 100, 244);
      expect(draw).toHaveBeenCalledWith(
        context,
        'か',
        expect.any(Number),
        expect.any(Number),
      );
    });

    it('読みが空なら本文だけを描く', () => {
      const draw = vi.spyOn(controller, 'drawVerticalCharacter');

      controller.drawRuby(context, { text: '春', ruby: '' }, 100, 200, 40, 44);
      expect(draw).toHaveBeenCalledOnce();
      expect(draw).toHaveBeenCalledWith(context, '春', 100, 200);
    });
  });

  describe('drawMeta', () => {
    it('作者表示の指定に従ってメタ情報を描画する', () => {
      const draw = vi.spyOn(controller, 'drawVerticalText');

      controller.authorTarget.checked = false;
      controller.drawMeta(context, { bottomY: 900 });
      expect(draw).not.toHaveBeenCalled();

      controller.authorTarget.checked = true;
      controller.drawMeta(context, { bottomY: 900 });
      expect(draw).toHaveBeenCalledWith(
        context,
        '詠み人',
        180,
        expect.any(Number),
        38,
      );
    });
  });

  describe('download', () => {
    it('ネイティブ共有では生成画像に本文と短歌詳細URLを添える', async () => {
      const blob = new Blob(['image'], { type: 'image/png' });
      vi.spyOn(controller, 'createImageBlob').mockResolvedValue(blob);
      vi.spyOn(controller, 'shouldUseNativeShare').mockReturnValue(true);
      const downloadBlob = vi.spyOn(controller, 'downloadBlob');
      navigator.share.mockResolvedValue();

      await controller.download();

      expect(navigator.share).toHaveBeenCalledWith({
        files: [
          expect.objectContaining({
            name: '春の歌.png',
            type: 'image/png',
            size: blob.size,
          }),
        ],
        title: '春の歌',
        text: '春の歌\n\nhttps://example.com/posts/1',
        url: 'https://example.com/posts/1',
      });
      expect(navigator.share.mock.calls[0][0].files[0]).toBeInstanceOf(File);
      expect(downloadBlob).not.toHaveBeenCalled();
    });

    it('共有非対応なら共有を試さず画像をダウンロードする', async () => {
      const blob = new Blob(['image'], { type: 'image/png' });
      vi.spyOn(controller, 'createImageBlob').mockResolvedValue(blob);
      vi.spyOn(controller, 'shouldUseNativeShare').mockReturnValue(false);
      const downloadBlob = vi
        .spyOn(controller, 'downloadBlob')
        .mockImplementation(() => {});

      await controller.download();
      expect(downloadBlob).toHaveBeenCalledWith(blob, '春の歌.png');

      expect(navigator.share).not.toHaveBeenCalled();
    });

    it('共有に失敗したら同じ画像をダウンロードする', async () => {
      const blob = new Blob(['image'], { type: 'image/png' });
      vi.spyOn(controller, 'createImageBlob').mockResolvedValue(blob);
      vi.spyOn(controller, 'shouldUseNativeShare').mockReturnValue(true);
      const downloadBlob = vi
        .spyOn(controller, 'downloadBlob')
        .mockImplementation(() => {});
      navigator.share.mockRejectedValue(new Error('共有失敗'));
      await controller.download();
      expect(navigator.share).toHaveBeenCalledOnce();
      expect(downloadBlob).toHaveBeenCalledOnce();
      expect(downloadBlob).toHaveBeenCalledWith(blob, '春の歌.png');
    });

    it('ユーザーが共有を中止した場合はダウンロードしない', async () => {
      vi.spyOn(controller, 'createImageBlob').mockResolvedValue(
        new Blob(['image'], { type: 'image/png' }),
      );
      vi.spyOn(controller, 'shouldUseNativeShare').mockReturnValue(true);
      const downloadBlob = vi.spyOn(controller, 'downloadBlob');
      navigator.share.mockRejectedValue(new DOMException('', 'AbortError'));

      await controller.download();

      expect(navigator.share).toHaveBeenCalledOnce();
      expect(downloadBlob).not.toHaveBeenCalled();
    });
  });

  describe('shouldUseNativeShare', () => {
    it.each([
      [true, true, true],
      [true, false, false],
      [false, true, false],
      [false, false, false],
    ])(
      'ファイル共有可否が%s、タッチ端末判定が%sなら%sを返す',
      (canShare, touch, expected) => {
        const shareData = { files: [new File(['image'], '春.png')] };
        navigator.canShare.mockReturnValue(canShare);
        window.matchMedia.mockReturnValue({ matches: touch });

        expect(controller.shouldUseNativeShare(shareData)).toBe(expected);
        expect(navigator.canShare).toHaveBeenCalledWith(shareData);
      },
    );
  });

  describe('createImageBlob', () => {
    it('canvasからPNG Blobを生成する', async () => {
      await expect(controller.createImageBlob()).resolves.toEqual(
        expect.objectContaining({ type: 'image/png' }),
      );
      expect(canvas.toBlob).toHaveBeenCalledWith(
        expect.any(Function),
        'image/png',
      );
    });

    it('canvasがnullを返したら画像生成エラーにする', async () => {
      canvas.toBlob.mockImplementationOnce((callback) => callback(null));
      await expect(controller.createImageBlob()).rejects.toThrow(
        '短歌画像の生成に失敗しました',
      );
    });
  });

  describe('downloadBlob', () => {
    it('Blobのダウンロード後にオブジェクトURLを解放する', () => {
      vi.useFakeTimers();
      const click = vi
        .spyOn(HTMLAnchorElement.prototype, 'click')
        .mockImplementation(() => {});

      controller.downloadBlob(new Blob(['image']), '春.png');

      expect(click).toHaveBeenCalledOnce();
      expect(URL.createObjectURL).toHaveBeenCalledOnce();
      vi.runAllTimers();
      expect(URL.revokeObjectURL).toHaveBeenCalledWith('blob:image');
    });
  });

  describe('releaseModalFocus', () => {
    it('モーダル内にフォーカスがあれば閉じる前に解除する', () => {
      const modal = document.createElement('div');
      const button = document.createElement('button');
      modal.append(button);
      document.body.append(modal);
      button.focus();
      const blur = vi.spyOn(button, 'blur');

      controller.releaseModalFocus({ currentTarget: modal });

      expect(blur).toHaveBeenCalledOnce();
    });
  });
});
