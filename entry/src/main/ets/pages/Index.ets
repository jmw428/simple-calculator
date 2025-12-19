import hilog from '@ohos.hilog';

@Entry
@Component
struct SimpleCalculator {
  private TAG: string = 'SimpleCalculator';
  private DOMAIN: number = 0x0001;
  @State displayText: string = '0';
  private isNewExpression: boolean = true;
  private operators: string[] = ['+', '-', '×', '÷'];

  safeCalculate(expression: string): string {
    try {
      let expr = expression.replace(/×/g, '*').replace(/÷/g, '/');
      expr = expr.replace(/[+\-*/.]$/, '');

      if (!/^[0-9+\-*/.()]+$/.test(expr)) {
        throw new Error('无效表达式');
      }

      const tokens = this.tokenize(expr);
      const rpn = this.toRPN(tokens);
      return this.calculateRPN(rpn);
    } catch (error) {
      hilog.error(this.DOMAIN, this.TAG, `计算错误: ${error}`);
      return '错误';
    }
  }

  tokenize(expr: string): string[] {
    const tokens: string[] = [];
    let numBuffer = '';

    for (let i = 0; i < expr.length; i++) {
      const char = expr[i];

      if ('0123456789.'.includes(char)) {
        numBuffer += char;
      } else {
        if (numBuffer) {
          tokens.push(numBuffer);
          numBuffer = '';
        }
        if ('+-*/()'.includes(char)) {
          tokens.push(char);
        }
      }
    }

    if (numBuffer) {
      tokens.push(numBuffer);
    }

    return tokens;
  }

  toRPN(tokens: string[]): string[] {
    const output: string[] = [];
    const operators: string[] = [];

    for (const token of tokens) {
      if (!isNaN(parseFloat(token))) {
        output.push(token);
      } else if ('+-*/'.includes(token)) {
        const tokenPrecedence = this.getPrecedence(token);
        while (operators.length > 0 && operators[operators.length - 1] !== '(' &&
          this.getPrecedence(operators[operators.length - 1]) >= tokenPrecedence) {
          output.push(operators.pop()!);
        }
        operators.push(token);
      } else if (token === '(') {
        operators.push(token);
      } else if (token === ')') {
        while (operators.length > 0 && operators[operators.length - 1] !== '(') {
          output.push(operators.pop()!);
        }
        operators.pop();
      }
    }

    while (operators.length > 0) {
      output.push(operators.pop()!);
    }

    return output;
  }

  getPrecedence(op: string): number {
    if (op === '+' || op === '-') {
      return 1;
    } else if (op === '*' || op === '/') {
      return 2;
    } else {
      return 0;
    }
  }

  calculateRPN(rpn: string[]): string {
    const stack: number[] = [];

    for (const token of rpn) {
      if (!isNaN(parseFloat(token))) {
        stack.push(parseFloat(token));
      } else {
        const b = stack.pop()!;
        const a = stack.pop()!;

        if (token === '+') {
          stack.push(a + b);
        } else if (token === '-') {
          stack.push(a - b);
        } else if (token === '*') {
          stack.push(a * b);
        } else if (token === '/') {
          if (b === 0) {
            throw new Error('除零错误');
          }
          stack.push(a / b);
        }
      }
    }

    const result = stack.pop()!;
    return Number.isInteger(result) ? result.toString() : parseFloat(result.toFixed(10)).toString();
  }

  handleButtonClick(value: string): void {
    hilog.debug(this.DOMAIN, this.TAG, `按钮: ${value}`);

    if (value === 'C') {
      this.clearDisplay();
      return;
    } else if (value === '←') {
      this.deleteLast();
      return;
    } else if (value === '=') {
      this.calculate();
      return;
    } else if (value === '%') {
      this.calculatePercentage();
      return;
    }

    if (value === '.' || (value >= '0' && value <= '9')) {
      this.handleNumberOrDecimal(value);
    } else if (this.operators.includes(value)) {
      this.handleOperator(value);
    }
  }

  handleNumberOrDecimal(value: string): void {
    if (this.displayText === '0' || this.displayText === '错误' || this.isNewExpression) {
      this.displayText = value === '.' ? '0.' : value;
      this.isNewExpression = false;
    } else {
      if (value === '.') {
        const lastSegment = this.getLastNumberSegment();
        if (lastSegment.includes('.')) {
          return;
        }
      }
      this.displayText += value;
    }
  }

  handleOperator(value: string): void {
    if ((this.displayText === '错误' || this.displayText === '0') && value !== '-') {
      return;
    }

    const lastChar = this.displayText.slice(-1);

    if (this.isOperator(lastChar)) {
      this.displayText = this.displayText.slice(0, -1) + value;
    } else if (lastChar === '.') {
      this.displayText += '0' + value;
    } else {
      this.displayText += value;
    }

    this.isNewExpression = false;
  }

  isOperator(char: string): boolean {
    return this.operators.includes(char);
  }

  getLastNumberSegment(): string {
    const expr = this.displayText;
    let lastSegment = '';

    for (let i = expr.length - 1; i >= 0; i--) {
      const char = expr[i];
      if (this.isOperator(char) || char === '(' || char === ')') {
        break;
      }
      lastSegment = char + lastSegment;
    }

    return lastSegment;
  }

  clearDisplay(): void {
    this.displayText = '0';
    this.isNewExpression = true;
  }

  deleteLast(): void {
    if (this.displayText.length > 1) {
      this.displayText = this.displayText.slice(0, -1);
    } else {
      this.displayText = '0';
      this.isNewExpression = true;
    }
  }

  calculatePercentage(): void {
    try {
      const currentValue = parseFloat(this.displayText);
      if (!isNaN(currentValue)) {
        this.displayText = (currentValue / 100).toString();
        this.isNewExpression = true;
      }
    } catch (error) {
      this.displayText = '错误';
      this.isNewExpression = true;
    }
  }

  calculate(): void {
    if (this.displayText === '0' || this.displayText === '') {
      return;
    }

    const result = this.safeCalculate(this.displayText);
    this.displayText = result;
    this.isNewExpression = true;
  }

  build() {
    Column() {
      Text(this.displayText)
        .fontSize(50)
        .fontWeight(FontWeight.Bold)
        .textAlign(TextAlign.End)
        .backgroundColor('#F0F0F0')
        .width('100%')
        .height(120)
        .margin({ top: 20 })
        .padding({ left: 20, right: 20 })

      Column({ space: 12 }) {
        Row({ space: 12 }) {
          Button('C')
            .width(80)
            .height(80)
            .backgroundColor('#FF4444')
            .fontColor(Color.White)
            .fontSize(24)
            .onClick(() => this.clearDisplay())
          Button('←')
            .width(80)
            .height(80)
            .backgroundColor('#FF9500')
            .fontColor(Color.White)
            .fontSize(24)
            .onClick(() => this.deleteLast())
          Button('÷')
            .width(80)
            .height(80)
            .backgroundColor('#FF9500')
            .fontColor(Color.White)
            .fontSize(24)
            .onClick(() => this.handleButtonClick('÷'))
          Button('×')
            .width(80)
            .height(80)
            .backgroundColor('#FF9500')
            .fontColor(Color.White)
            .fontSize(24)
            .onClick(() => this.handleButtonClick('×'))
        }

        Row({ space: 12 }) {
          Button('7')
            .width(80)
            .height(80)
            .backgroundColor('#E0E0E0')
            .fontColor(Color.Black)
            .fontSize(24)
            .onClick(() => this.handleButtonClick('7'))
          Button('8')
            .width(80)
            .height(80)
            .backgroundColor('#E0E0E0')
            .fontColor(Color.Black)
            .fontSize(24)
            .onClick(() => this.handleButtonClick('8'))
          Button('9')
            .width(80)
            .height(80)
            .backgroundColor('#E0E0E0')
            .fontColor(Color.Black)
            .fontSize(24)
            .onClick(() => this.handleButtonClick('9'))
          Button('-')
            .width(80)
            .height(80)
            .backgroundColor('#FF9500')
            .fontColor(Color.White)
            .fontSize(24)
            .onClick(() => this.handleButtonClick('-'))
        }

        Row({ space: 12 }) {
          Button('4')
            .width(80)
            .height(80)
            .backgroundColor('#E0E0E0')
            .fontColor(Color.Black)
            .fontSize(24)
            .onClick(() => this.handleButtonClick('4'))
          Button('5')
            .width(80)
            .height(80)
            .backgroundColor('#E0E0E0')
            .fontColor(Color.Black)
            .fontSize(24)
            .onClick(() => this.handleButtonClick('5'))
          Button('6')
            .width(80)
            .height(80)
            .backgroundColor('#E0E0E0')
            .fontColor(Color.Black)
            .fontSize(24)
            .onClick(() => this.handleButtonClick('6'))
          Button('+')
            .width(80)
            .height(80)
            .backgroundColor('#FF9500')
            .fontColor(Color.White)
            .fontSize(24)
            .onClick(() => this.handleButtonClick('+'))
        }

        Row({ space: 12 }) {
          Button('1')
            .width(80)
            .height(80)
            .backgroundColor('#E0E0E0')
            .fontColor(Color.Black)
            .fontSize(24)
            .onClick(() => this.handleButtonClick('1'))
          Button('2')
            .width(80)
            .height(80)
            .backgroundColor('#E0E0E0')
            .fontColor(Color.Black)
            .fontSize(24)
            .onClick(() => this.handleButtonClick('2'))
          Button('3')
            .width(80)
            .height(80)
            .backgroundColor('#E0E0E0')
            .fontColor(Color.Black)
            .fontSize(24)
            .onClick(() => this.handleButtonClick('3'))
          Button('=')
            .width(80)
            .height(172)
            .backgroundColor('#007AFF')
            .fontColor(Color.White)
            .fontSize(24)
            .onClick(() => this.handleButtonClick('='))
        }

        Row({ space: 12 }) {
          Button('0')
            .width(172)
            .height(80)
            .backgroundColor('#E0E0E0')
            .fontColor(Color.Black)
            .fontSize(24)
            .onClick(() => this.handleButtonClick('0'))
          Button('.')
            .width(80)
            .height(80)
            .backgroundColor('#E0E0E0')
            .fontColor(Color.Black)
            .fontSize(24)
            .onClick(() => this.handleButtonClick('.'))
          Blank()
            .width(80)
            .height(80)
        }
      }
      .width('100%')
      .margin({ top: 10 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.White)
    .padding(20)
  }
}