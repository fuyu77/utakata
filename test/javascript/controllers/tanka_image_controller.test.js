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
  const tanka = '春の駅改札越しに手を振れば母の手袋だけがまぶしい';
  const url = 'https://utakatanka.jp/tanka/123';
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
        data-tanka-image-author-name-value="水野花子"
        data-tanka-image-tanka-value="${tanka}"
        data-tanka-image-tanka-text-value="${tanka}"
        data-tanka-image-url-value="${url}"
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

  function drawnText() {
    return context.fillText.mock.calls.map(([text]) => text).join('');
  }

  describe('connect', () => {
    it('初期表示では背景の上に短歌と歌人名を描く', () => {
      expect(context.fillRect).toHaveBeenCalledWith(
        0,
        0,
        canvas.width,
        canvas.height,
      );
      expect(drawnText()).toBe(`${tanka}水野花子`);
    });
  });

  describe('selectPreset', () => {
    it('選択した配色を入力欄と画像に反映する', () => {
      const background = controller.backgroundColorTarget;
      const text = controller.textColorTarget;
      const original = [background.value, text.value];

      controller.presetTarget.value = 'sora';
      controller.selectPreset();

      expect(background.value).not.toBe(original[0]);
      expect(text.value).not.toBe(original[1]);
      expect(context.fillStyle).toBe(text.value);
    });

    it('不明な値なら既定の配色に戻す', () => {
      const background = controller.backgroundColorTarget;
      const text = controller.textColorTarget;
      const defaults = [background.value, text.value];
      controller.presetTarget.value = 'sora';
      controller.selectPreset();

      controller.presetTarget.value = 'unknown';
      controller.selectPreset();

      expect([background.value, text.value]).toEqual(defaults);
      expect(context.fillStyle).toBe(text.value);
    });
  });

  describe('render', () => {
    it('ルビは読みも含めて描き、改行と縦中横のタグは文字として描かない', () => {
      context.fillText.mockClear();
      controller.tankaValue =
        '<span class="tate">12</span>時のチャイムが鳴れば\n<ruby>屋上<rt>おくじょう</rt></ruby>に海を見に行く昼休みです';
      controller.authorTarget.checked = false;

      controller.render();

      expect(drawnText()).toBe(
        '12時のチャイムが鳴れば屋上おくじょうに海を見に行く昼休みです',
      );
    });

    it('「作者名を表示」をオフにして再描画すると変更後の本文だけが残る', () => {
      context.fillText.mockClear();
      const revised = '夏の夜の冷蔵庫から桃を出すふたりで暮らす最後の夜に';
      controller.tankaValue = revised;
      controller.authorTarget.checked = false;

      controller.render();

      expect(drawnText()).toBe(revised);
    });
  });

  describe('drawBackground', () => {
    it('指定した背景色でキャンバス全体を塗る', () => {
      context.fillRect.mockClear();
      controller.backgroundColorTarget.value = '#abcdef';

      controller.drawBackground(context);

      expect(context.fillStyle).toBe('#abcdef');
      expect(context.fillRect).toHaveBeenCalledWith(
        0,
        0,
        canvas.width,
        canvas.height,
      );
    });
  });

  describe('parseTanka', () => {
    it('短歌のHTMLから本文・改行・ルビ・縦中横を読み取る', () => {
      controller.tankaValue =
        '春\n<ruby>霞<rt>かすみ</rt></ruby><span class="tate">12</span>';

      expect(controller.parseTanka()).toEqual([
        { type: 'character', text: '春', rowSpan: 1 },
        { type: 'newline', text: '\n', rowSpan: 0 },
        { type: 'ruby', text: '霞', ruby: 'かすみ', rowSpan: 1 },
        { type: 'upright', text: '12', rowSpan: 1 },
      ]);
    });
  });

  describe('parseChildNodes', () => {
    it('入れ子の要素から本文を順に取り出してコメントを除く', () => {
      const element = document.createElement('div');
      element.innerHTML = '春<!--注釈--><em>秋</em>';

      expect(controller.parseChildNodes(element.childNodes)).toEqual([
        { type: 'character', text: '春', rowSpan: 1 },
        { type: 'character', text: '秋', rowSpan: 1 },
      ]);
    });
  });

  describe('parseNode', () => {
    it('ルビの括弧と読みを除いた親文字の数だけ行を使う', () => {
      const ruby = document.createElement('ruby');
      ruby.innerHTML = '春日<rp>(</rp><rt>かすが</rt><rp>)</rp>';

      expect(controller.parseNode(ruby)).toEqual([
        { type: 'ruby', text: '春日', ruby: 'かすが', rowSpan: 2 },
      ]);
    });

    it('読みの指定がなければ空文字にする', () => {
      const ruby = document.createElement('ruby');
      ruby.textContent = '春';

      expect(controller.parseNode(ruby)).toEqual([
        { type: 'ruby', text: '春', ruby: '', rowSpan: 1 },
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
    it('行数が増えると文字を縮め、長い列でも下限を保つ', () => {
      const size = (rowSpan) =>
        controller.calculateFontSize(
          context,
          [{ type: 'character', rowSpan }],
          100,
          1.08,
        );

      expect(size(1)).toBeGreaterThan(size(25));
      expect(size(25)).toBeGreaterThan(size(30));
      expect(size(100)).toBe(size(30));
      expect(size(100)).toBeGreaterThan(0);
    });
  });

  describe('drawTanka', () => {
    it('改行したら左の列の先頭に移る', () => {
      context.fillText.mockClear();
      controller.tankaValue = '春夏\n秋';

      controller.drawTanka(context);

      const [spring, summer, autumn] = context.fillText.mock.calls;
      expect(drawnText()).toBe('春夏秋');
      expect(summer[2]).toBeGreaterThan(spring[2]);
      expect(autumn[1]).toBeLessThan(spring[1]);
      expect(autumn[2]).toBe(spring[2]);
    });

    it('本文が空ならエラーにする', () => {
      controller.tankaValue = '';

      expect(() => controller.drawTanka(context)).toThrow();
    });
  });

  describe('drawTankaUnit', () => {
    it('縦中横は複数の数字をひとまとまりで描く', () => {
      vi.clearAllMocks();
      context.measureText.mockReturnValue({ width: 100 });

      controller.drawTankaUnit(
        context,
        { type: 'upright', text: '12' },
        50,
        60,
        40,
        44,
      );

      expect(context.fillText.mock.calls.map(([text]) => text)).toEqual(['12']);
      expect(context.scale).toHaveBeenCalledWith(0.4, 1);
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
    it('本文の右側に読みを添える', () => {
      context.fillText.mockClear();

      controller.drawRuby(
        context,
        { text: '春日', ruby: 'かすが' },
        100,
        200,
        40,
        44,
      );

      expect(drawnText()).toBe('春日かすが');
      const [base, , reading] = context.fillText.mock.calls;
      expect(reading[1]).toBeGreaterThan(base[1]);
    });

    it('読みが空なら本文だけを描く', () => {
      context.fillText.mockClear();

      controller.drawRuby(context, { text: '春', ruby: '' }, 100, 200, 40, 44);

      expect(drawnText()).toBe('春');
    });
  });

  describe('drawMeta', () => {
    it('「作者名を表示」がオンのときだけ歌人名を描く', () => {
      context.fillText.mockClear();
      controller.authorTarget.checked = false;
      controller.drawMeta(context, { bottomY: 900 });
      expect(drawnText()).toBe('');

      controller.authorTarget.checked = true;
      controller.drawMeta(context, { bottomY: 900 });
      expect(drawnText()).toBe('水野花子');
    });
  });

  describe('drawVerticalText', () => {
    it('指定位置から行間に従って下方向に一文字ずつ描く', () => {
      context.fillText.mockClear();

      controller.drawVerticalText(context, '春夏', 10, 20, 30);

      expect(context.fillText.mock.calls).toEqual([
        ['春', 10, 20],
        ['夏', 10, 50],
      ]);
    });
  });

  describe('download', () => {
    let click;

    beforeEach(() => {
      click = vi
        .spyOn(HTMLAnchorElement.prototype, 'click')
        .mockImplementation(() => {});
    });

    it('ネイティブ共有では生成画像に本文と短歌詳細URLを添える', async () => {
      navigator.canShare.mockReturnValue(true);
      window.matchMedia.mockReturnValue({ matches: true });

      await controller.download();

      expect(navigator.share).toHaveBeenCalledWith({
        files: [
          expect.objectContaining({
            name: `${tanka}.png`,
            type: 'image/png',
          }),
        ],
        title: tanka,
        text: `${tanka}\n\n${url}`,
        url,
      });
      expect(navigator.share.mock.calls[0][0].files[0]).toBeInstanceOf(File);
      expect(click).not.toHaveBeenCalled();
    });

    it('共有非対応なら共有を試さず画像をダウンロードする', async () => {
      navigator.canShare.mockReturnValue(false);

      await controller.download();

      expect(navigator.share).not.toHaveBeenCalled();
      expect(click.mock.instances[0].download).toBe(`${tanka}.png`);
    });

    it('共有に失敗したら画像をダウンロードする', async () => {
      navigator.canShare.mockReturnValue(true);
      window.matchMedia.mockReturnValue({ matches: true });
      navigator.share.mockRejectedValue(new Error('共有失敗'));

      await controller.download();

      expect(navigator.share).toHaveBeenCalledOnce();
      expect(click.mock.instances[0].download).toBe(`${tanka}.png`);
    });

    it('共有をキャンセルしたときは画像をダウンロードしない', async () => {
      navigator.canShare.mockReturnValue(true);
      window.matchMedia.mockReturnValue({ matches: true });
      navigator.share.mockRejectedValue(new DOMException('', 'AbortError'));

      await controller.download();

      expect(navigator.share).toHaveBeenCalledOnce();
      expect(click).not.toHaveBeenCalled();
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
      await expect(controller.createImageBlob()).rejects.toThrow();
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

      controller.releaseModalFocus({ currentTarget: modal });

      expect(document.activeElement).not.toBe(button);
    });

    it('モーダル外のフォーカスを維持する', () => {
      const modal = document.createElement('div');
      const button = document.createElement('button');
      document.body.append(button);
      button.focus();

      controller.releaseModalFocus({ currentTarget: modal });

      expect(document.activeElement).toBe(button);
    });
  });
});
