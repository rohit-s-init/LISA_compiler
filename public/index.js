// ================================
// Expression → AST → Execution Order
// ================================

// ================================
// TEST
// ================================


let inst = [];
let compiler_variables = [];
let sp = 0xffff;
let varTypes = {
    "int": {
        size: 4,
        initVal: 0
    }
}



function manageExpression(expression) {

    function parseExpressionToAST(input) {
        const tokens = [];
        let i = 0;

        while (i < input.length) {
            const c = input[i];

            if (c === ' ') {
                i++;
                continue;
            }

            if (/[0-9]/.test(c)) {
                let num = '';
                while (/[0-9]/.test(input[i])) num += input[i++];
                tokens.push({ type: 'NUMBER', value: num });
                continue;
            }

            if (/[a-z]/i.test(c)) {
                tokens.push({ type: 'IDENT', value: c });
                i++;
                continue;
            }

            if ('+-*/()'.includes(c)) {
                tokens.push({ type: c });
                i++;
                continue;
            }

            throw new Error("Invalid character: " + c);
        }

        let pos = 0;

        function peek() {
            return tokens[pos];
        }

        function consume(type) {
            const t = tokens[pos];
            if (!t || t.type !== type) {
                throw new Error(`Expected ${type}`);
            }
            pos++;
            return t;
        }

        function parseExpr() {
            let node = parseTerm();
            while (peek() && (peek().type === '+' || peek().type === '-')) {
                if (peek().type === '+') {
                    consume('+');
                    node = { type: "operator", operator: "Add", left: node, right: parseTerm() };
                }
                if (peek().type === '-') {
                    consume('-');
                    node = { type: "operator", operator: "Sub", left: node, right: parseTerm() };
                }
            }
            return node;
        }

        function parseTerm() {
            let node = parseFactor();
            while (peek() && (peek().type === '*' || peek().type === '/')) {
                if (peek().type === '*') {
                    consume('*');
                    node = { type: "operator", operator: "Mul", left: node, right: parseFactor() };
                }
                if (peek().type === '/') {
                    consume('/');
                    node = { type: "operator", operator: "Div", left: node, right: parseFactor() };
                }
            }
            return node;
        }

        function parseFactor() {
            const t = peek();

            if (t.type === 'NUMBER') {
                consume('NUMBER');
                return { type: "Number", value: t.value };
            }

            if (t.type === 'IDENT') {
                consume('IDENT');
                return { type: "Identifier", name: t.value };
            }

            if (t.type === '(') {
                consume('(');
                const node = parseExpr();
                consume(')');
                return node;
            }

            throw new Error("Unexpected token");
        }

        return parseExpr();
    }

    // ---------- EXECUTION ORDER (POSTORDER) ----------
    function printExecutionOrder(ast) {
        let arr = [];
        function visit(node) {
            if (!node) return;



            // Left
            visit(node.left);

            // Right
            visit(node.right);

            // Execute node
            if (node.type === "Number") {
                // console.log(node.value);
            } else if (node.type === "Identifier") {
                // console.log(node.name);
            } else {
                // console.log(node.type);
            }

            arr.push(node);
        }

        visit(ast);

        return arr;
    }

    const input = expression;
    const ast = parseExpressionToAST(input);

    console.log("Execution Order (Postorder):");
    let list = printExecutionOrder(ast);

    let priority_stack = list.reverse();
    let temp_stack = [];
    let isT1Occupied = false;
    let pT1 = 0;


    let t1 = -1;
    let len = priority_stack.length;



    if (list.length == 1) {
        if (list[0].type == "Identifier") {
            inst.push(`${sp} <- ${compiler_variables.find(val => (val.name == list[0].name)).address}`)
            // console.log(list)
            return;
        }
    }

    for (let i = 0; i < len; i++) {
        let entry = priority_stack.pop();
        console.log(entry)

        if (entry.type != "operator") {
            temp_stack.push(entry);
            if (isT1Occupied) {
                console.log(pT1);
                pT1++;
                if (pT1 == 3) {

                    inst.push(`stack_push(t1)`);
                    isT1Occupied = false;
                    pT1 = 0;

                }

            }
            continue;
        }

        let opp = entry.operator;
        console.log(opp);

        if (isT1Occupied == false) {
            let a0 = temp_stack.pop();
            if (a0.type == "ram_used") {
                inst.push("t1 <- ram.pop()\n");
            }
            let b0 = temp_stack.pop();
            if (b0.type == "ram_used") {
                inst.push("t1 <- ram.pop()\n");
            }


            // cleck err
            if (!compiler_variables.find((variable) => { return variable.name == a0.name })?.address && a0.name) {
                console.error("cannot use variable before initializing " + a0.name);
                console.log(compiler_variables);
                return;
            }
            if (!compiler_variables.find((variable) => { return variable.name == b0.name })?.address && b0.name) {
                console.error("cannot use variable before initializing " + b0.name);
                console.log(compiler_variables);
                return;
            }

            inst.push(`t2 <- ${a0.name ? compiler_variables.find((variable) => { return variable.name == a0.name }).address : a0.value}`);
            inst.push(`t3 <- ${b0.name ? compiler_variables.find((variable) => { return variable.name == b0.name }).address : b0.value}`);
            inst.push(`t1 <- ${opp}(t2,t3)`);

            temp_stack.push({ type: 'use_ram', name: "stack_pop()" });

            isT1Occupied = true;
        }
        else if (isT1Occupied == true) {
            console.log(pT1)
            if (pT1 == 1) {
                let a0 = t1;
                temp_stack.pop();
                let b0 = temp_stack.pop();


                // cleck err
                if (!compiler_variables.find((variable) => { return variable.name == b0.name })?.address && b0.name) {
                    console.error("cannot use variable before initializing " + b0.name);
                    console.log(compiler_variables);
                    return;
                }

                inst.push(`t2 <- ${b0.name ? compiler_variables.find((variable) => { return variable.name == b0.name }).address : b0.value}`);
                inst.push(`t1 <- ${opp}(t1,t2)`);

                pT1 = 0;

                temp_stack.push({ type: 'use_ram', name: "stack_pop()" });
            }
            if (pT1 == 2) {
                let a0 = temp_stack.pop();
                let b0 = t1;
                temp_stack.pop()

                // cleck err
                if (!compiler_variables.find((variable) => { return variable.name == a0.name })?.address && a0.name) {
                    console.error("cannot use variable before initializing " + a0.name);
                    console.log(compiler_variables);
                    return;
                }

                inst.push(`t2 <- ${a0.name ? compiler_variables.find((variable) => { return variable.name == a0.name }).address : a0.value}`);
                inst.push(`t1 <- ${opp}(t2, t1)`);

                pT1 = 0;

                temp_stack.push({ type: 'use_ram', name: "stack_pop()" });
            }
        }
        // console.log(isT1Occupied)
        console.log(isT1Occupied)
        if (isT1Occupied) {
            console.log(pT1);
            pT1++;
            if (pT1 == 3) {

                inst.push(`stack_push(t1)`);
                isT1Occupied = false;
                pT1 = 0;

            }

        }



    }


}

function createVariable(name, initVal, type, expression) {

    compiler_variables.push({
        name: name,
        initVal: initVal ? initVal : varTypes[type].size,
        type: type,
        size: varTypes[type].size,
        address: sp -= varTypes[type].size
    })

    if (!expression) {
        inst.push(`stack_push(${initVal})`);
    }
    else {
        manageExpression(expression);
        console.log("inside mamage expression")
        console.log(tokenize(expression));
        if (expression) {
            inst.push(`${sp}<- T1`);
        }
        inst.push(`inc_stack(${varTypes[type].size})`);
    }

}


// manageExpression("a+(b+c)*(d+e)");
// createVariable('a', 0, 'int', '1+(2+3)*(2+1)+2');
// createVariable('a', 10, 'int', false);
// createVariable('b', 0, 'int', 'a*a');
// manageExpression("a+b")

// console.log(inst);
// console.log(compiler_variables)



function conveyInstruction(inst) {
    function isNumeric(str) {
        return !isNaN(str) && !isNaN(parseFloat(str));
    }

    let splitLine = inst.trim().split(" ");

    // Pattern 1 : initialization only → `int a`
    if (splitLine.length === 2 && splitLine[0] === "int") {
        return "initialise_variable";
    }

    // Pattern 2 : constant assignment → `int a = 10`
    if (splitLine[0] === "int" && splitLine[2] === "=" && isNumeric(splitLine[3])) {
        return "create_variable_assign_constant";
    }

    // Pattern 3 : expression assignment → `int a = b*2+3`
    if (splitLine[0] === "int" && splitLine[2] === "=") {
        return "create_variable_assign_expression";
    }

    return "unknown";
}



function tokenize(line) {
    line = line.trim();
    const tokens = [];
    const assignIndex = line.indexOf("=");
    let beforeAssign = assignIndex !== -1 ? line.slice(0, assignIndex) : line;
    let expression = assignIndex !== -1 ? line.slice(assignIndex + 1).trim() : null;
    beforeAssign = beforeAssign.replace(/\s+/g, " ").trim();
    const parts = beforeAssign.split(" ");
    console.log(beforeAssign);
    console.log(expression);
    console.log(parts);

    // variables
    if (varTypes[line.split(" ")[0]]) {
        // Split into 3 logical parts: datatype, identifier, (optional) assignment
        const assignIndex = line.indexOf("=");
        let beforeAssign = assignIndex !== -1 ? line.slice(0, assignIndex) : line;
        let expression = assignIndex !== -1 ? line.slice(assignIndex + 1).trim() : null;

        // normalize spaces
        beforeAssign = beforeAssign.replace(/\s+/g, " ").trim();
        const parts = beforeAssign.split(" ");


        // datatype token → ex: int, float, string
        if (parts[0]) {
            tokens.push({ type: "DATATYPE", value: parts[0] });
        }

        // variable name token
        if (parts[1]) {
            tokens.push({ type: "IDENTIFIER", value: parts[1] });
        }

        // assignment operator "="
        if (assignIndex !== -1) {
            tokens.push({ type: "ASSIGN", value: "=" });
        }

        // RHS — detect type
        if (expression !== null) {
            if (/^[0-9]+$/.test(expression)) {
                tokens.push({ type: "NUMBER_LITERAL", value: Number(expression) });
            } else {
                tokens.push({ type: "EXPRESSION", value: expression }); // full expression
            }
        }
    }

    // let i = 0;

    // function isDigit(ch) { return /[0-9]/.test(ch); }
    // function isAlpha(ch) { return /[a-z_]/i.test(ch); }
    // function isAlphaNum(ch) { return /[a-z0-9_]/i.test(ch); }
    // let expr = line; 
    // while (i < expr.length) {
    //     let c = expr[i];

    //     // ignore spaces
    //     if (c === ' ') {
    //         i++;
    //         continue;
    //     }

    //     // number OR number_identifier
    //     if (isDigit(c)) {
    //         let text = "";
    //         while (isAlphaNum(expr[i])) text += expr[i++];

    //         // if begins with digit but has letters → NUMBER_IDENT
    //         if (/[a-z_]/i.test(text)) {
    //             tokens.push({ type: "NUMBER_IDENT", value: text });
    //         } else {
    //             tokens.push({ type: "NUMBER", value: text });
    //         }
    //         continue;
    //     }

    //     // identifier
    //     if (isAlpha(c)) {
    //         let text = "";
    //         while (isAlphaNum(expr[i])) text += expr[i++];
    //         tokens.push({ type: "IDENT", value: text });
    //         continue;
    //     }

    //     // operators or brackets → return raw
    //     if ("+-*/(){}[]".includes(c)) {
    //         tokens.push({ type: c, value: c });
    //         i++;
    //         continue;
    //     }

    //     throw new Error("Invalid char: " + c);
    // }

    // splitting expression


    return tokens;
}

function operateOnLine(line) {
    let instType = conveyInstruction(line);
    if (instType == "create_variable_assign_constant") {
        let split = tokenize(line);
        createVariable(split[1].value, split[3].value, split[0].value, false);
    }
    if (instType == "create_variable_assign_expression") {
        let split = tokenize(line);
        // console.log(split)

        createVariable(split[1].value, 0, split[0].value, split[3].value);
    }
    if (instType == "initialise_variable") {
        let split = tokenize(line);


        createVariable(split[1].value, varTypes[split[0].value].initVal, split[0].value, false);
    }
}


operateOnLine("int a = 10")
operateOnLine("int b = 1")
// operateOnLine("int c")

// console.log(compiler_variables)
console.log(inst)