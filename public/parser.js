let data = [
  { name: 'int', type: 'KEYWORD' },
  { name: 'a', type: 'IDENTIFIERS' },
  { name: '=', type: 'OPERATOR' },
  { name: '10', type: 'CONSTANTS' },
  { name: 'int', type: 'KEYWORD' },
  { name: 'b', type: 'IDENTIFIERS' },
  { name: '=', type: 'OPERATOR' },
  { name: '20', type: 'CONSTANTS' },
  { name: 'int', type: 'KEYWORD' },
  { name: 'c', type: 'IDENTIFIERS' },
  { name: '=', type: 'OPERATOR' },
  { name: 'a', type: 'IDENTIFIERS' },
  { name: '+', type: 'OPERATOR' },
  { name: 'b', type: 'IDENTIFIERS' },
  { name: 'if', type: 'KEYWORD' },
  { name: '(', type: 'PUNCUATION' },
  { name: 'a', type: 'IDENTIFIERS' },
  { name: '>', type: 'OPERATOR' },
  { name: 'b', type: 'IDENTIFIERS' },
  { name: ')', type: 'PUNCUATION' },
  { name: '{', type: 'PUNCUATION' },
  { name: 'int', type: 'KEYWORD' },
  { name: 'z', type: 'IDENTIFIERS' },
  { name: '=', type: 'OPERATOR' },
  { name: '10', type: 'CONSTANTS' },
  { name: 'z', type: 'IDENTIFIERS' },
  { name: '=', type: 'OPERATOR' },
  { name: 'z', type: 'IDENTIFIERS' },
  { name: '+', type: 'OPERATOR' },
  { name: '10', type: 'CONSTANTS' },
  { name: '}', type: 'PUNCUATION' }
]

export default class Parser {
    constructor(tokens) {
        this.tokens = tokens;
        this.pos = 0;
        this.parseTree = [];
        this.lineNo = 0;
    }
    peek(i = 0) {
        return this.tokens[this.pos + i];
    }
    consume(tokObj) {
        const tok = this.peek();
        // if (!tok || tok.type !== tokObj.type) throw new Error(`Expected ${tokObj.type}, got ${tok?.type}`);
        this.pos++;
        return tok;
    }
    parseProgram() {
        const body = [];
        while (this.peek()) {
            if (this.peek(2)?.name == "=" && this.peek(1)?.type == "IDENTIFIERS" && this.peek()?.type == "KEYWORD") {
                body.push(this.parseVariableDeclr())
            }
            if (this.peek(1)?.name == "=" && this.peek()?.type == "IDENTIFIERS") {
                body.push(this.parseAssignmentStatement())
            }
            if (this.peek()?.name == "if" && this.peek(1)?.name == "(") {
                body.push(this.parseConditional())
            }
            if (this.peek()?.type == "KEYWORD" && this.peek(1)?.type == "IDENTIFIERS" && this.peek(2)?.name == "(") {
                body.push(this.parseFunctionDefine())
            }

            if(this.peek() == ";"){
                this.consume();
                this.lineNo++;
            }


        }
        return { type: "Program", body };
    }
    parseStatement() {
        const t = this.peek();

        // int a = 10;
        if (t.type === "IDENT" && t.value === "int") {
            return this.parseVarDecl();
        }

        // a = a + 5;
        if (t.type === "IDENT") {
            return this.parseAssignment();
        }

        console.log(t)
        throw new Error("Unexpected token: " + t.type);
    }









    parseBlock() {
        this.consume({ name: "{", type: "PUNCUATION" });

        const body = [];
        while (this.peek() && this.peek().name !== "}") {
            body.push(this.parseStatements());
        }

        this.consume({ name: "}", type: "PUNCUATION" });

        return { type: "Block", body };
    }

    parseStatements() {
        console.log(this.peek())
        console.log(this.peek(1))
        console.log(this.peek(2))
        if (this.peek(2)?.name == "=" && this.peek(1)?.type == "IDENTIFIERS" && this.peek()?.type == "KEYWORD") {
            console.log("variable declaration")
            return this.parseVariableDeclr();
        }
        if (this.peek(1)?.name == "=" && this.peek()?.type == "IDENTIFIERS") {
            return this.parseAssignmentStatement();
        }
        if (this.peek()?.name == "if" && this.peek(1)?.name == "(") {
            return this.parseConditional();
        }
        if (this.peek()?.type == "KEYWORD" && this.peek(1)?.type == "IDENTIFIERS" && this.peek(2)?.name == "(") {
            return this.parseFunctionDefine();
        }
    }



    parseFunctionDefine() {
        let returnType = this.peek().name;
        this.consume({ name: undefined, type: "KEYWORD" });
        let funcName = this.peek().name;
        this.consume({ name: "(", type: "PUNCUATION" });

        let params = [];

        while (this.peek().name != ")") {

            params.push({
                rtnType: this.peek().name,
                name: this.peek(1)
            })
            this.consume({ name: undefined, type: "KEYWORD" });
            this.consume({ name: undefined, type: "IDENTIFIERS" });

            if (this.peek().name == ",") {
                this.consume({ name: ",", type: "PUNCUATION" });
            }

        }

        this.consume({ name: ")", type: "PUNCUATION" });

        let block = this.parseBlock();

        return {
            rtnType: returnType,
            funcName: funcName,
            block: block
        }


    }

    parseConditional() {
        this.consume({ name: "if", type: "KEYWORD" });
        this.consume({ name: "(", type: "PUNCUATION" });
        let conditionalExp = this.parseExpression();
        this.consume({ name: ")", type: "PUNCUATION" });
        const ifBlock = this.parseBlock();
        let ifBody = {
            expression: conditionalExp,
            block: ifBlock
        }

        const elseIfBody = [];
        while (this.peek()?.name == "else" && this.peek(1)?.name == "if") {
            this.consume({ name: "else", type: "KEYWORD" });
            this.consume({ name: "if", type: "KEYWORD" });
            this.consume({ name: "(", type: "PUNCUATION" });
            let conditionalElseExp = this.parseExpression();
            this.consume({ name: ")", type: "PUNCUATION" });
            let conditionalElseBlock = this.parseBlock();

            elseIfBody.push({
                expression: conditionalElseExp,
                block: conditionalElseBlock
            })
        }

        let elseBody;
        if (this.peek()?.name == "else") {
            this.consume({ name: "else", type: "KEYWORD" });
            let conditionalElseBlock = this.parseBlock();
            elseBody = {
                block: conditionalElseBlock
            };
        }

        return {
            type: "conditional",
            if: ifBody,
            elseif: elseIfBody,
            else: elseBody
        }
    }

    parseVariableDeclr() {
        console.log("in parse variable declaration")
        let dataType = this.peek().name;
        this.consume({ name: undefined, type: "KEYWORD" });
        let varName = this.peek().name;
        this.consume({ name: undefined, type: "IDENTIFIERS" });
        this.consume({ name: "=", type: "OPERATOR" });
        let expression = this.parseExpression();

        return {
            type: "var_declaration",
            dataType: dataType,
            varName: varName,
            expression: expression
        }


    }

    parseAssignmentStatement() {
        let varName = this.peek().name;
        this.consume({ name: undefined, type: "IDENTIFIERS" });
        this.consume({ name: "=", type: "OPERATOR" });
        let expression = this.parseExpression();

        return {
            type: "var_assignment",
            varName: varName,
            expression: expression
        }
    }








    parseExpression() {
        let node = this.parseLogical();
        return node;
    }

    parseLogical() {
        let node = this.parseEquality();
        while (this.peek()?.name == "&&") {
            this.consume({ name: "&&", type: "OPERATOR" })
            node = { main: "&&", left: node, right: this.parseEquality() };
        }
        return node;
    }

    parseEquality() {
        let node = this.parseComparator();
        while (this.peek()?.name == "==") {
            this.consume({ name: "==", type: "OPERATOR" })
            node = { main: "==", left: node, right: this.parseComparator() };
        }
        return node;
    }

    parseComparator() {
        let node = this.parseAdder();
        while (this.peek()?.name == ">") {
            this.consume({ name: ">", type: "OPERATOR" })
            node = { main: ">", left: node, right: this.parseAdder() };
        }
        return node;
    }

    parseAdder() {
        let node = this.parseMult();
        while (this.peek()?.name == "+") {
            this.consume({ name: "+", type: "OPERATOR" })
            node = { main: "+", left: node, right: this.parseMult() };
        }
        return node;
    }

    parseMult() {
        let node = this.parsePow();
        while (this.peek()?.name == "*") {
            this.consume({ name: "*", type: "OPERATOR" })
            node = { main: "*", left: node, right: this.parsePow() };
        }
        return node;
    }

    parsePow() {
        let node = this.parsePrimary();
        while (this.peek()?.name == "^") {
            this.consume({ name: "^", type: "OPERATOR" })
            node = { main: "^", left: node, right: this.parsePrimary() };
        }
        return node;
    }


    parsePrimary() {

        if (!this.peek()) return null;

        if (this.peek()?.type == "CONSTANTS") {
            let node = { main: this.peek(), left: null, right: null };
            this.consume({ name: undefined, type: "CONSTANTS" })
            return node;
        }
        if (this.peek()?.type == "IDENTIFIERS") {
            let node = { main: this.peek(), left: null, right: null };
            this.consume({ name: undefined, type: "IDENTIFIERS" })
            return node;
        }

        if (this.peek()?.name == "(") {
            this.consume({ name: "(", type: "PUNCUATION" });
            let exp = this.parseExpression();
            this.consume({ name: ")", type: "PUNCUATION" });
            return exp;
        }


        console.log(this.peek())
        throw new Error("Unexpected token: " + JSON.stringify(this.peek()));


    }





}



let parser = new Parser(data);
console.log(JSON.stringify(parser.parseProgram(),null,2))
