


export class AnnubisFuncBackend {
    constructor(ast, globalVarTable, globalFuncTable) {
        this.ast = ast;
        this.pos = 0;
        this.varTable = [];
        this.assignedAdd = 0;
        this.instructions = [];
        this.operator = "OPERATOR";
        this.constant = "CONSTANTS";
        this.identifier = "IDENTIFIERS";
        this.globalFuncTable = globalFuncTable;
        this.globalVarTable = globalVarTable;
        this.block = ast.block;
        this.basePointer = 0;
        let paramPtr = 24;
        this.funcAddress = 0;
        this.t1 = 12;
        this.t2 = 8;
        this.t3 = 4;
        // console.log(ast)
        // 4 for return ram address 4 for return(rom) and 4 for bp storage skipped params start from 
        this.paramsTable = ast.params.reverse().map((param) => {


            if (param.dataType == "int") {
                paramPtr += 4;
            }
            else if (param.dataType == "short") {
                paramPtr += 2;
            }
            else if (param.dataType == "byte") {
                paramPtr += 1;
            }

            let rtnData = {
                "name": param.name,
                "dataType": param.dataType,
                "type": param.identifier,
                "address": paramPtr
            }

            return rtnData;
        })

        this.instructions.push(`PUSH_STACK_R:4 bp;  //function  ${this.ast.funcName}`)
        this.instructions.push(`INC_STACK_D:1 12`)
        this.instructions.push(`READ_STACK:4 bp`)
        this.instructions.push(`UPD_BP_REG:4 bp`)
        this.instructions.push(`increase dtak by frame size`);

    }
    updateFuncAddress(address) {
        this.funcAddress = address;
    }
    peek(i = 0) {
        return this.ast.block.body[this.pos + i];
    }
    consume() {
        console.log("consuming")
        this.pos++;
    }
    assignAddress(bytes) { let rtnAddress = this.assignedAdd; this.assignedAdd -= bytes; return rtnAddress }
    pushInst(inst) {
        if (typeof inst == 'object') {
            console.log("pushing instruction into inside the object section")
            inst.forEach(element => {
                this.instructions.push(element);
            });
            return;
        }
        this.instructions.push(inst);
    }
    findVar(varName) {
        let ele = undefined;
        if (this.varTable.find((value) => (value.name == varName))) {
            ele = { ...this.varTable.find((value) => (value.name == varName)), access: "local" };
        }
        else if (this.paramsTable.find((value) => (value.name == varName))) {
            ele = { ...this.paramsTable.find((value) => (value.name == varName)), access: "param" }
        }
        else if (this.globalVarTable.find((value) => (value.name == varName))) {
            ele = { ...this.globalVarTable.find((value) => (value.name == varName)), access: "global" }
        }
        if (!ele.name) {
            throw "cannot find the element : " + varName + " function : " + this.ast.name;
        } else {
            // console.log("element found elename : "+varName);
            // console.log(ele);
            return ele;
        }

    }
    getDatatypeBytes(dataType) {
        if (dataType == "int") {
            return 4;
        }
        else if (dataType == "short") {
            return 2;
        }
        else if (dataType == "byte") {
            return 1;
        }
    }


    genAssembly() {
        let assembly = [];
        console.log(this.peek())

        console.log("inside func assembly")

        while (this.peek()) {
            let isArgumentParsed = false;

            console.log(this.peek())



            // console.log("parsing inside the peek")
            // console.log(this.peek().type)
            if (this.peek()?.type == "var_declaration") {
                console.log("parsing in var declr")
                assembly.push(this.parse_statements());
                isArgumentParsed = true;
            }

            if (this.peek()?.type == "var_assignment") {
                assembly.push(this.parse_statements());
                isArgumentParsed = true;
            }

            if (this.peek()?.type == "rtn_statement") {
                assembly.push(this.parse_statements());
                isArgumentParsed = true;
            }





            if (!isArgumentParsed) {
                throw "invalid syntax buddy , check for some weird keyword or syntax" + JSON.stringify(this.peek())
            }



        }

        this.pushInst(`UPDATE_STACK_R:4 bp;`)
        this.pushInst(`DEC_STACK_D:4 12`)
        this.pushInst(`POP_STACK:4 bp;`)
        this.pushInst(`UPD_BP_REG:2 bp;`)
        this.pushInst(`RTN;   // end function ${this.ast.funcName}`)

        console.log("generated assembly in function is as follows")
        console.log(assembly)
        return assembly;
    }



    parse_statements() {
        if (this.peek()?.type == "var_declaration") {
            return (this.parse_var_declaration());
        }

        if (this.peek()?.type == "var_assignment") {
            return (this.parse_var_assign());
        }

        if (this.peek()?.type == "rtn_statement") {
            return (this.parseReturnStatement());
        }

    }


    parseReturnStatement() {
        const rtnType = this.ast.rtnType;
        const bytes = this.getDatatypeBytes(rtnType);

        let getAssemblyForExpStack = (list, bytes, type) => {

            console.log("generating assembly for the stack")
            console.log(type)

            let priority_stack = list.reverse();
            let temp_stack = [];
            let isT1Occupied = false;
            let pT1 = 0;
            let inst = [];


            let t1 = -1;
            let len = priority_stack.length;

            let getOppName = function (opp) {
                console.log("in get opp")
                if (opp == "+") {
                    return "ADD"
                }
                if (opp == "*") {
                    return "MUL"
                }
            }



            if (list.length == 1) {
                if (list[0].type == "IDENTIFIERS") {
                    inst.push(`${sp} <- ${this.findVar(val => (val.name == list[0].name)).address}`)
                    // console.log(list)
                    return;
                }
            }

            for (let i = 0; i < len; i++) {
                let entry = priority_stack.pop();
                console.log(entry)

                if (entry.type != "OPERATOR") {
                    temp_stack.push(entry);
                    if (isT1Occupied) {
                        console.log(pT1);
                        pT1++;
                        if (pT1 == 3) {

                            // inst.push(`stack_push(t1)`);
                            inst.push(`PUSH_STACK_D:${bytes} t1;`);
                            isT1Occupied = false;
                            pT1 = 0;

                        }

                    }


                    continue;
                }

                let opp = entry.name;
                console.log(opp);

                if (isT1Occupied == false) {
                    let a0 = temp_stack.pop();
                    if (a0.type == "ram_used") {
                        // inst.push("t1 <- ram.pop()\n");
                        inst.push(`POP_STACK:${bytes} t1;\n`);
                    }
                    let b0 = temp_stack.pop();
                    if (b0.type == "ram_used") {
                        // inst.push("t1 <- ram.pop()\n");
                        inst.push(`POP_STACK:${bytes} t1;\n`);
                    }


                    // cleck err
                    // if (!this.findVar((variable) => { return variable.name == a0.name })?.address && a0.name) {
                    //     console.error("cannot use variable before initializing " + a0.name);
                    //     console.log(this.varTable);
                    //     return;
                    // }
                    // if (!this.findVar((variable) => { return variable.name == b0.name })?.address && b0.name) {
                    //     console.error("cannot use variable before initializing " + b0.name);
                    //     console.log(this.varTable);
                    //     return;
                    // }

                    // inst.push(`t2 <- ${a0.name ? this.findVar((variable) => { return variable.name == a0.name }).address : a0.value}`);
                    // inst.push(`t3 <- ${b0.name ? this.findVar((variable) => { return variable.name == b0.name }).address : b0.value}`);
                    // inst.push(`t1 <- ${opp}(t2,t3)`);
                    if (a0.type == this.constant) {
                        // inst.push(`t2 <- ${a0.name}`);
                        inst.push(`LOAD:${bytes} t2,${a0.name}`);
                    }
                    else if (a0.type == this.identifier) {
                        // inst.push(`t2 <- ${this.findVar(a0.name).name}`);
                        if (this.findVar(a0.name).dataType != type) {
                            throw {
                                tokenNo: this.pos,
                                err: "type not matching buddy " + this.peek().varName
                            }
                        }

                        if (this.findVar(a0.name).access == "local") {
                            inst.push(`COPY:${bytes}:gn,bp,bp t2,${this.findVar(a0.name).address}`);
                        }
                        else if (this.findVar(a0.name).access == "param") {
                            inst.push(`COPY:${bytes}:gn,bp,bp t2,${this.findVar(a0.name).address}`);
                        }
                        else if (this.findVar(a0.name).access == "global") {
                            inst.push(`COPY:${bytes}:gn,gn,gn t2,${this.findVar(a0.name).address}`);
                        }

                    }
                    else if (a0.type == "use_ram") {
                        // inst.push(`t2 <- stack_pop()`);
                        inst.push(`POP_STACK:${bytes} t2`);
                    }

                    if (b0.type == this.constant) {
                        // inst.push(`t3 <- ${b0.name}`);
                        inst.push(`LOAD:${bytes} t3,${b0.name}`);
                    }
                    else if (b0.type == this.identifier) {
                        // inst.push(`t3 <- ${this.findVar(b0.name).name}`);
                        if (this.findVar(b0.name).dataType != type) {
                            throw {
                                tokenNo: this.pos,
                                err: "type not matching buddy " + this.peek().varName
                            }
                        }
                        if (this.findVar(b0.name).access == "local") {
                            inst.push(`COPY:${bytes}:gn,bp,bp t3,${this.findVar(b0.name).address}`);
                        }
                        else if (this.findVar(b0.name).access == "param") {
                            inst.push(`COPY:${bytes}:gn,bp,bp t3,${this.findVar(b0.name).address}`);
                        }
                        else if (this.findVar(b0.name).access == "global") {
                            inst.push(`COPY:${bytes}:gn,gn,gn t3,${this.findVar(b0.name).address}`);
                        }
                        // inst.push(`COPY:${bytes} t3,${this.findVar(b0.name).address}`);
                    }
                    else if (b0.type == "use_ram") {
                        // inst.push(`t3 <- stack_pop()`);
                        inst.push(`POP_STACK:${bytes} t3`);
                    }

                    // inst.push(`t1 <- ${opp}(t2,t3)`);
                    inst.push(`${getOppName(opp)}:${bytes} t2,t3,t1`);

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
                        // if (!this.findVar((variable) => { return variable.name == b0.name })?.address && b0.name) {
                        //     console.error("cannot use variable before initializing " + b0.name);
                        //     console.log(this.varTable);
                        //     return;
                        // }

                        // inst.push(`t2 <- ${b0.name ? this.findVar((variable) => { return variable.name == b0.name }).address : b0.value}`);
                        // inst.push(`t1 <- ${opp}(t1,t2)`);
                        if (b0.type == this.constant) {
                            // inst.push(`t2 <- ${b0.name}`);
                            inst.push(`LOAD:${bytes} t2,${b0.name}`)
                        }
                        else if (b0.type == this.identifier) {
                            // inst.push(`t2 <- ${this.findVar(b0.name).name}`);
                            if (this.findVar(b0.name).dataType != type) {
                                throw {
                                    tokenNo: this.pos,
                                    err: "type not matching buddy " + this.peek().varName
                                }
                            }
                            if (this.findVar(b0.name).access == "local") {
                                inst.push(`COPY:${bytes}:gn,bp,bp t2,${this.findVar(b0.name).address}`);
                            }
                            else if (this.findVar(b0.name).access == "param") {
                                inst.push(`COPY:${bytes}:gn,bp,bp t2,${this.findVar(b0.name).address}`);
                            }
                            else if (this.findVar(b0.name).access == "global") {
                                inst.push(`COPY:${bytes}:gn,gn,gn t2,${this.findVar(b0.name).address}`);
                            }
                            // inst.push(`COPY:${bytes} t2,${this.findVar(b0.name).address}`);
                        }
                        else if (b0.type == "use_ram") {
                            // inst.push(`t2 <- stack_pop()`);
                            inst.push(`POP_STACK:${bytes} t2;`);
                        }
                        // inst.push(`t2 <- ${b0.name}`);
                        // inst.push(`t1 <- ${opp}(t1,t2)`);
                        inst.push(`${getOppName(opp)}I:${bytes} t1,t2;`)

                        pT1 = 0;

                        temp_stack.push({ type: 'use_ram', name: "stack_pop()" });
                    }
                    if (pT1 == 2) {
                        let a0 = temp_stack.pop();
                        let b0 = t1;
                        temp_stack.pop()

                        // cleck err
                        // if (!this.findVar((variable) => { return variable.name == a0.name })?.address && a0.name) {
                        //     console.error("cannot use variable before initializing " + a0.name);
                        //     console.log(this.varTable);
                        //     return;
                        // }

                        // inst.push(`t2 <- ${a0.name ? this.findVar((variable) => { return variable.name == a0.name }).address : a0.value}`);
                        // inst.push(`t1 <- ${opp}(t2, t1)`);
                        if (a0.type == this.constant) {
                            // inst.push(`t2 <- ${a0.name}`);
                            inst.push(`LOAD:${bytes} t2,${a0.name};`)
                        }
                        else if (a0.type == this.identifier) {
                            // inst.push(`t2 <- ${this.findVar(a0.name).name}`);
                            if (this.findVar(a0.name).dataType != type) {
                                throw "type not matching buddy " + this.peek().varName

                            }
                            if (this.findVar(a0.name).access == "local") {
                                inst.push(`COPY:${bytes}:gn,bp,bp t2,${this.findVar(a0.name).address}`);
                            }
                            else if (this.findVar(a0.name).access == "param") {
                                inst.push(`COPY:${bytes}:gn,bp,bp t2,${this.findVar(a0.name).address}`);
                            }
                            else if (this.findVar(a0.name).access == "global") {
                                inst.push(`COPY:${bytes}:gn,gn,gn t2,${this.findVar(a0.name).address}`);
                            }
                            // inst.push(`COPY:${bytes} t2,${this.findVar(a0.name).address}`);
                        }
                        else if (a0.type == "use_ram") {
                            // inst.push(`t2 <- stack_pop()`);
                            inst.push(`POP_STACK:${bytes} t2`);
                        }
                        // inst.push(`t2 <- ${a0.name}`);
                        // inst.push(`t1 <- ${opp}(t2, t1)`);
                        inst.push(`${getOppName(opp)}I:${bytes} t2,t1;`)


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

                        // inst.push(`stack_push(t1)`);
                        inst.push(`PUSH_STACK:${bytes} t1;`);
                        isT1Occupied = false;
                        pT1 = 0;

                    }

                }



            }

            console.log("printing instruction se")
            console.log(inst)

            return inst;
        }

        let getExpressionStack = () => {


            let arr = [];
            let printPostorder = (expTree, parentExpTree) => {

                if (!parentExpTree) {
                    console.log("undefined exp tree")
                }



                if (!expTree.right && !expTree.left) {
                    if (!expTree.main.name) {
                        console.log("returning undefined")
                    }
                    return expTree.main;

                }

                let left = (printPostorder(expTree.left, expTree));
                if (left) {
                    arr.push(left);
                }
                let right = (printPostorder(expTree.right, expTree));
                if (right) {
                    arr.push(right)
                }
                arr.push(expTree.main)

            }

            printPostorder(this.peek().expression);

            return arr;
        }



        let exp = this.peek().expression;
        if (exp.left == undefined && exp.right == undefined && exp.main.type == this.constant) {
            console.log("parsing inside the return constant value")
            console.log(bytes)
            this.pushInst(`LOAD:${bytes} t1,${exp.main.name};`);
            this.pushInst(`MOVE:${bytes}:bp,gn,gn 6,t1;`);
        }
        else if (exp.left == undefined && exp.right == undefined && exp.main.type == this.identifier) {
            const writeFrom = this.findVar(exp.main.name).access == "global" ? 'gn' : 'bp';
            this.pushInst(`MOVE:${bytes}:bp,${writeFrom},${writeFrom} 6,${this.findVar(exp.main.name).address};`);
        } else {
            let execSeq = getExpressionStack();
            console.log("printing the exec sequence")
            console.log(execSeq);
            console.log(this.ast)
            let returnExpInst = getAssemblyForExpStack(execSeq, this.getDatatypeBytes(this.ast.rtnType), this.ast.rtnType)
            this.pushInst(returnExpInst);
            this.pushInst(`MOVE:${bytes}:bp,gn,gn 6,t1;`);
        }


        this.consume();
    }

    parse_var_declaration() {
        // console.log("inside parse var declr")


        let getAssemblyForExpStack = (list, bytes, type) => {


            let priority_stack = list.reverse();
            let temp_stack = [];
            let isT1Occupied = false;
            let pT1 = 0;
            let inst = [];


            let t1 = -1;
            let len = priority_stack.length;

            let getOppName = function (opp) {
                console.log("in get opp")
                if (opp == "+") {
                    return "ADD"
                }
                if (opp == "*") {
                    return "MUL"
                }
            }



            if (list.length == 1) {
                if (list[0].type == "IDENTIFIERS") {
                    inst.push(`${sp} <- ${this.findVar(val => (val.name == list[0].name)).address}`)
                    // console.log(list)
                    return;
                }
            }

            for (let i = 0; i < len; i++) {
                let entry = priority_stack.pop();
                console.log(entry)

                if (entry.type != "OPERATOR") {
                    temp_stack.push(entry);
                    if (isT1Occupied) {
                        console.log(pT1);
                        pT1++;
                        if (pT1 == 3) {

                            // inst.push(`stack_push(t1)`);
                            inst.push(`PUSH_STACK_R:${bytes}:bp,bp,bp ${this.t1};`);
                            isT1Occupied = false;
                            pT1 = 0;

                        }

                    }


                    continue;
                }

                let opp = entry.name;
                console.log(opp);

                if (isT1Occupied == false) {
                    let a0 = temp_stack.pop();
                    if (a0.type == "ram_used") {
                        // inst.push("t1 <- ram.pop()\n");
                        inst.push(`POP_STACK:${bytes}:gn,gn,bp ${this.t1};\n`);
                    }
                    let b0 = temp_stack.pop();
                    if (b0.type == "ram_used") {
                        // inst.push("t1 <- ram.pop()\n");
                        inst.push(`POP_STACK:${bytes}:gn,gn,bp ${this.t1};\n`);
                    }


                    // cleck err
                    // if (!this.findVar((variable) => { return variable.name == a0.name })?.address && a0.name) {
                    //     console.error("cannot use variable before initializing " + a0.name);
                    //     console.log(this.varTable);
                    //     return;
                    // }
                    // if (!this.findVar((variable) => { return variable.name == b0.name })?.address && b0.name) {
                    //     console.error("cannot use variable before initializing " + b0.name);
                    //     console.log(this.varTable);
                    //     return;
                    // }

                    // inst.push(`t2 <- ${a0.name ? this.findVar((variable) => { return variable.name == a0.name }).address : a0.value}`);
                    // inst.push(`t3 <- ${b0.name ? this.findVar((variable) => { return variable.name == b0.name }).address : b0.value}`);
                    // inst.push(`t1 <- ${opp}(t2,t3)`);
                    if (a0.type == this.constant) {
                        // inst.push(`t2 <- ${a0.name}`);
                        inst.push(`LOAD:${bytes}:bp,bp,bp ${this.t2},${a0.name}`);
                    }
                    else if (a0.type == this.identifier) {
                        // inst.push(`t2 <- ${this.findVar(a0.name).name}`);
                        if (this.findVar(a0.name).dataType != type) {
                            throw {
                                tokenNo: this.pos,
                                err: "type not matching buddy " + this.peek().varName
                            }
                        }

                        if (this.findVar(a0.name).access == "local") {
                            inst.push(`COPY:${bytes}:bp,bp,bp ${this.t2},${this.findVar(a0.name).address}`);
                        }
                        else if (this.findVar(a0.name).access == "param") {
                            inst.push(`COPY:${bytes}:bp,bp,bp ${this.t2},${this.findVar(a0.name).address}`);
                        }
                        else if (this.findVar(a0.name).access == "global") {
                            inst.push(`COPY:${bytes}:bp,gn,gn ${this.t2},${this.findVar(a0.name).address}`);
                        }

                    }
                    else if (a0.type == "use_ram") {
                        // inst.push(`t2 <- stack_pop()`);
                        inst.push(`POP_STACK:${bytes}:gn,gn,bp ${this.t2}`);
                    }

                    if (b0.type == this.constant) {
                        // inst.push(`t3 <- ${b0.name}`);
                        inst.push(`LOAD:${bytes}:bp,bp,bp ${this.t3},${b0.name}`);
                    }
                    else if (b0.type == this.identifier) {
                        // inst.push(`t3 <- ${this.findVar(b0.name).name}`);
                        if (this.findVar(b0.name).dataType != type) {
                            throw {
                                tokenNo: this.pos,
                                err: "type not matching buddy " + this.peek().varName
                            }
                        }
                        if (this.findVar(b0.name).access == "local") {
                            inst.push(`COPY:${bytes}:bp,bp,bp ${this.t3},${this.findVar(b0.name).address}`);
                        }
                        else if (this.findVar(b0.name).access == "param") {
                            inst.push(`COPY:${bytes}:bp,bp,bp ${this.t3},${this.findVar(b0.name).address}`);
                        }
                        else if (this.findVar(b0.name).access == "global") {
                            inst.push(`COPY:${bytes}:bp,gn,gn ${this.t3},${this.findVar(b0.name).address}`);
                        }
                        // inst.push(`COPY:${bytes} t3,${this.findVar(b0.name).address}`);
                    }
                    else if (b0.type == "use_ram") {
                        // inst.push(`t3 <- stack_pop()`);
                        inst.push(`POP_STACK:${bytes}:gn,gn,bp ${this.t3}`);
                    }

                    // inst.push(`t1 <- ${opp}(t2,t3)`);
                    inst.push(`${getOppName(opp)}:${bytes}:bp,bp,bp ${this.t2},${this.t3},${this.t1}`);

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
                        // if (!this.findVar((variable) => { return variable.name == b0.name })?.address && b0.name) {
                        //     console.error("cannot use variable before initializing " + b0.name);
                        //     console.log(this.varTable);
                        //     return;
                        // }

                        // inst.push(`t2 <- ${b0.name ? this.findVar((variable) => { return variable.name == b0.name }).address : b0.value}`);
                        // inst.push(`t1 <- ${opp}(t1,t2)`);
                        if (b0.type == this.constant) {
                            // inst.push(`t2 <- ${b0.name}`);
                            inst.push(`LOAD:${bytes}:bp,bp,bp ${this.t2},${b0.name}`)
                        }
                        else if (b0.type == this.identifier) {
                            // inst.push(`t2 <- ${this.findVar(b0.name).name}`);
                            if (this.findVar(b0.name).dataType != type) {
                                throw {
                                    tokenNo: this.pos,
                                    err: "type not matching buddy " + this.peek().varName
                                }
                            }
                            if (this.findVar(b0.name).access == "local") {
                                inst.push(`COPY:${bytes}:bp,bp,bp ${this.t2},${this.findVar(b0.name).address}`);
                            }
                            else if (this.findVar(b0.name).access == "param") {
                                inst.push(`COPY:${bytes}:bp,bp,bp ${this.t2},${this.findVar(b0.name).address}`);
                            }
                            else if (this.findVar(b0.name).access == "global") {
                                inst.push(`COPY:${bytes}:bp,gn,gn ${this.t2},${this.findVar(b0.name).address}`);
                            }
                            // inst.push(`COPY:${bytes} t2,${this.findVar(b0.name).address}`);
                        }
                        else if (b0.type == "use_ram") {
                            // inst.push(`t2 <- stack_pop()`);
                            inst.push(`POP_STACK:${bytes}:gn:gn:bp ${this.t2};`);
                        }
                        // inst.push(`t2 <- ${b0.name}`);
                        // inst.push(`t1 <- ${opp}(t1,t2)`);
                        inst.push(`${getOppName(opp)}I:${bytes}:bp,bp,bp ${this.t1},${this.t2};`)

                        pT1 = 0;

                        temp_stack.push({ type: 'use_ram', name: "stack_pop()" });
                    }
                    if (pT1 == 2) {
                        let a0 = temp_stack.pop();
                        let b0 = t1;
                        temp_stack.pop()

                        // cleck err
                        // if (!this.findVar((variable) => { return variable.name == a0.name })?.address && a0.name) {
                        //     console.error("cannot use variable before initializing " + a0.name);
                        //     console.log(this.varTable);
                        //     return;
                        // }

                        // inst.push(`t2 <- ${a0.name ? this.findVar((variable) => { return variable.name == a0.name }).address : a0.value}`);
                        // inst.push(`t1 <- ${opp}(t2, t1)`);
                        if (a0.type == this.constant) {
                            // inst.push(`t2 <- ${a0.name}`);
                            inst.push(`LOAD:${bytes}:bp,bp,bp ${this.t2},${a0.name};`)
                        }
                        else if (a0.type == this.identifier) {
                            // inst.push(`t2 <- ${this.findVar(a0.name).name}`);
                            if (this.findVar(a0.name).dataType != type) {
                                throw "type not matching buddy " + this.peek().varName

                            }
                            if (this.findVar(a0.name).access == "local") {
                                inst.push(`COPY:${bytes}:bp,bp,bp ${this.t2},${this.findVar(a0.name).address}`);
                            }
                            else if (this.findVar(a0.name).access == "param") {
                                inst.push(`COPY:${bytes}:bp,bp,bp ${this.t2},${this.findVar(a0.name).address}`);
                            }
                            else if (this.findVar(a0.name).access == "global") {
                                inst.push(`COPY:${bytes}:bp,gn,gn ${this.t2},${this.findVar(a0.name).address}`);
                            }
                            // inst.push(`COPY:${bytes} t2,${this.findVar(a0.name).address}`);
                        }
                        else if (a0.type == "use_ram") {
                            // inst.push(`t2 <- stack_pop()`);
                            inst.push(`POP_STACK:${bytes}:gn,gn,bp ${this.t2}`);
                        }
                        // inst.push(`t2 <- ${a0.name}`);
                        // inst.push(`t1 <- ${opp}(t2, t1)`);
                        inst.push(`${getOppName(opp)}I:${bytes}:bp,bp,bp ${this.t2},${this.t1};`)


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

                        // inst.push(`stack_push(t1)`);
                        inst.push(`PUSH_STACK:${bytes}:bp,gn,gn ${this.t1};`);
                        isT1Occupied = false;
                        pT1 = 0;

                    }

                }



            }

            console.log("printing instruction se")
            console.log(inst)

            return inst;
        }

        let getExpressionStack = () => {


            let arr = [];
            let printPostorder = (expTree, parentExpTree) => {

                if (!parentExpTree) {
                    console.log("undefined exp tree")
                }



                if (!expTree.right && !expTree.left) {
                    if (!expTree.main.name) {
                        console.log("returning undefined")
                    }
                    return expTree.main;

                }

                let left = (printPostorder(expTree.left, expTree));
                if (left) {
                    arr.push(left);
                }
                let right = (printPostorder(expTree.right, expTree));
                if (right) {
                    arr.push(right)
                }
                arr.push(expTree.main)

            }

            printPostorder(this.peek().expression);

            return arr;
        }


        if (this.peek().dataType == "int") {

            console.log("printing the peek()")
            console.log(this.peek())



            this.varTable.push({
                name: this.peek().varName,
                constDeclr: (this.peek().expression?.left == null && this.peek().expression?.right == null) ? (parseInt(this.peek().expression?.main.name) ? this.peek().expression?.main.name : null) : null,
                varDeclr: (this.peek().expression?.left == null && this.peek().expression?.right == null) ? (!parseInt(this.peek().expression?.main.name) ? this.peek().expression?.main : null) : null,
                expression: (this.peek().expression?.left != null || this.peek().expression?.right != null) ? this.peek().expression : null,
                size: 4,
                dataType: "int",
                address: this.assignAddress(4)
            })

            const variable = this.findVar(this.peek().varName);

            console.log("printing the variables")
            console.log(variable)

            if (variable.constDeclr) {
                this.pushInst(`LOAD:4:bp,bp,bp ${variable.address},${variable.constDeclr}`)
            }
            else if (variable.varDeclr) {
                console.log("printing the variables present in the compiler")
                console.log(this.varTable)
                console.log("finding the element" + " " + variable.varDeclr.name)
                // console.log(this.findVar(variable.varDeclr.name))
                const writeFrom = (this.findVar(variable.varDeclr.name))
                if (writeFrom.access == "global") {
                    this.pushInst(`COPY:4:bp,gn,gn ${variable.address},${this.findVar(variable.varDeclr.name).address}`)
                }
                else if (writeFrom.access == "local" || writeFrom.access == "param") {
                    this.pushInst(`COPY:4:bp,bp,bp ${variable.address},${this.findVar(variable.varDeclr.name).address}`)
                }
                // this.pushInst(`INC_STACK_D:1 4`);
            }
            else if (variable.expression) {
                let executionStack = getExpressionStack(this.peek().expression);
                // console.log(executionStack)
                let expInst = (getAssemblyForExpStack(executionStack, 4, "int"));
                this.pushInst(expInst)
                this.pushInst(`COPY:4:bp,bp,bp ${variable.address},${this.t1};`)
                // console.log("done")
            }



            // console.log(this.instructions)
            // console.log("passoing to consumer")
            this.consume();


        }
        else if (this.peek().dataType == "short") {

            console.log("printing the peek()")
            console.log(this.peek())

            this.varTable.push({
                name: this.peek().varName,
                constDeclr: (this.peek().expression?.left == null && this.peek().expression?.right == null) ? (parseInt(this.peek().expression?.main.name) ? this.peek().expression?.main.name : null) : null,
                varDeclr: (this.peek().expression?.left == null && this.peek().expression?.right == null) ? (!parseInt(this.peek().expression?.main.name) ? this.peek().expression?.main : null) : null,
                expression: (this.peek().expression?.left != null || this.peek().expression?.right != null) ? this.peek().expression : null,
                size: 2,
                dataType: "short",
                address: this.assignAddress(2)
            })

            const variable = this.findVar(this.peek().varName);

            console.log("printing the variables")
            console.log(variable)

            if (variable.constDeclr) {
                // this.pushInst(`PUSH_STACK_D:2 ${variable.constDeclr}`)
                this.pushInst(`LOAD:2:bp,bp,bp ${variable.address},${variable.constDeclr}`)
            }
            else if (variable.varDeclr) {
                console.log("printing the variables present in the compiler")
                console.log(this.varTable)
                console.log("finding the element" + " " + variable.varDeclr.name)
                console.log(this.findVar(variable.varDeclr.name))
                const writeFrom = (this.findVar(variable.varDeclr.name))
                if (writeFrom.access == "global") {
                    this.pushInst(`COPY:2:bp,gn,gn ${variable.address},${this.findVar(variable.varDeclr.name).address}`)
                }
                else if (writeFrom.access == "local" || writeFrom.access == "param") {
                    this.pushInst(`COPY:2:bp,bp,bp ${variable.address},${this.findVar(variable.varDeclr.name).address}`)
                }

            }
            else if (variable.expression) {
                let executionStack = getExpressionStack(this.peek().expression);
                // console.log(executionStack)
                let expInst = (getAssemblyForExpStack(executionStack, 2, "short"));
                this.pushInst(expInst)
                // this.pushInst(`PUSH_STACK_R:2 t1;`)
                this.pushInst(`COPY:2:bp,bp,bp ${variable.address},${this.t1};`)
                // console.log("done")
            }



            // console.log(this.instructions)
            // console.log("passoing to consumer")
            this.consume();


        }
        else if (this.peek().dataType == "byte") {

            console.log("printing the peek()")
            console.log(this.peek())

            this.varTable.push({
                name: this.peek().varName,
                constDeclr: (this.peek().expression?.left == null && this.peek().expression?.right == null) ? (parseInt(this.peek().expression?.main.name) ? this.peek().expression?.main.name : null) : null,
                varDeclr: (this.peek().expression?.left == null && this.peek().expression?.right == null) ? (!parseInt(this.peek().expression?.main.name) ? this.peek().expression?.main : null) : null,
                expression: (this.peek().expression?.left != null || this.peek().expression?.right != null) ? this.peek().expression : null,
                size: 1,
                dataType: "byte",
                address: this.assignAddress(1)
            })

            const variable = this.findVar(this.peek().varName);

            console.log("printing the variables")
            console.log(variable)

            if (variable.constDeclr) {
                this.pushInst(`LOAD:1:bp,bp,bp ${variable.address},${variable.constDeclr}`)
            }
            else if (variable.varDeclr) {
                console.log("printing the variables present in the compiler")
                console.log(this.varTable)
                console.log("finding the element" + " " + variable.varDeclr.name)
                console.log(this.findVar(variable.varDeclr.name))
                const writeFrom = (this.findVar(variable.varDeclr.name))
                if (writeFrom.access == "global") {
                    this.pushInst(`COPY:2:bp,gn,gn ${variable.address},${this.findVar(variable.varDeclr.name).address}`)
                }
                else if (writeFrom.access == "local" || writeFrom.access == "param") {
                    this.pushInst(`COPY:2:bp,bp,bp ${variable.address},${this.findVar(variable.varDeclr.name).address}`)
                }
            }
            else if (variable.expression) {
                let executionStack = getExpressionStack(this.peek().expression);
                // console.log(executionStack)
                let expInst = (getAssemblyForExpStack(executionStack, 1, "byte"));
                this.pushInst(expInst)
                // this.pushInst(`PUSH_STACK_R:1 t1;`)
                this.pushInst(`COPY:1:bp,bp,bp ${variable.address},${this.t1};`)
                // console.log("done")
            }



            // console.log(this.instructions)
            // console.log("passoing to consumer")
            this.consume();


        }
    }

    parse_var_assign() {
        // console.log("inside parse var declr")
        let refrenceVar = "";


        let getAssemblyForExpStack = (list, bytes, type) => {


            let priority_stack = list.reverse();
            let temp_stack = [];
            let isT1Occupied = false;
            let pT1 = 0;
            let inst = [];


            let t1 = -1;
            let len = priority_stack.length;

            let getOppName = function (opp) {
                console.log("in get opp")
                if (opp == "+") {
                    return "ADD"
                }
                if (opp == "*") {
                    return "MUL"
                }
            }



            if (list.length == 1) {
                if (list[0].type == "IDENTIFIERS") {
                    inst.push(`${sp} <- ${this.findVar(val => (val.name == list[0].name)).address}`)
                    // console.log(list)
                    return;
                }
            }

            for (let i = 0; i < len; i++) {
                let entry = priority_stack.pop();
                console.log(entry)

                if (entry.type != "OPERATOR") {
                    temp_stack.push(entry);
                    if (isT1Occupied) {
                        console.log(pT1);
                        pT1++;
                        if (pT1 == 3) {

                            // inst.push(`stack_push(t1)`);
                            inst.push(`PUSH_STACK_R:${bytes}:bp,bp,gn ${this.t1};`);
                            isT1Occupied = false;
                            pT1 = 0;

                        }

                    }


                    continue;
                }

                let opp = entry.name;
                console.log(opp);

                if (isT1Occupied == false) {
                    let a0 = temp_stack.pop();
                    if (a0.type == "ram_used") {
                        // inst.push("t1 <- ram.pop()\n");
                        inst.push(`POP_STACK:${bytes}:gn,gn,bp ${this.t1};\n`);
                    }
                    let b0 = temp_stack.pop();
                    if (b0.type == "ram_used") {
                        // inst.push("t1 <- ram.pop()\n");
                        inst.push(`POP_STACK:${bytes}:gn,gn,bp ${this.t1};\n`);
                    }


                    // cleck err
                    // if (!this.findVar((variable) => { return variable.name == a0.name })?.address && a0.name) {
                    //     console.error("cannot use variable before initializing " + a0.name);
                    //     console.log(this.varTable);
                    //     return;
                    // }
                    // if (!this.findVar((variable) => { return variable.name == b0.name })?.address && b0.name) {
                    //     console.error("cannot use variable before initializing " + b0.name);
                    //     console.log(this.varTable);
                    //     return;
                    // }

                    // inst.push(`t2 <- ${a0.name ? this.findVar((variable) => { return variable.name == a0.name }).address : a0.value}`);
                    // inst.push(`t3 <- ${b0.name ? this.findVar((variable) => { return variable.name == b0.name }).address : b0.value}`);
                    // inst.push(`t1 <- ${opp}(t2,t3)`);
                    if (a0.type == this.constant) {
                        // inst.push(`t2 <- ${a0.name}`);
                        inst.push(`LOAD:${bytes}:bp,gn,gn ${this.t2},${a0.name}`);
                    }
                    else if (a0.type == this.identifier) {
                        // inst.push(`t2 <- ${this.findVar(a0.name).name}`);
                        if (this.findVar(a0.name).dataType != type) {
                            throw {
                                tokenNo: this.pos,
                                err: "type not matching buddy " + this.peek().varName
                            }
                        }

                        if (this.findVar(a0.name).access == "local") {
                            inst.push(`COPY:${bytes}:bp,bp,bp ${this.t2},${this.findVar(a0.name).address}`);
                        }
                        else if (this.findVar(a0.name).access == "param") {
                            inst.push(`COPY:${bytes}:bp,bp,bp ${this.t2},${this.findVar(a0.name).address}`);
                        }
                        else if (this.findVar(a0.name).access == "global") {
                            inst.push(`COPY:${bytes}:bp,gn,gn ${this.t2},${this.findVar(a0.name).address}`);
                        }
                        // inst.push(`COPY:${bytes} t2,${this.findVar(a0.name).address}`);
                    }
                    else if (a0.type == "use_ram") {
                        // inst.push(`t2 <- stack_pop()`);
                        inst.push(`POP_STACK:${bytes}:gn,gn,bp ${this.t2}`);
                    }

                    if (b0.type == this.constant) {
                        // inst.push(`t3 <- ${b0.name}`);
                        inst.push(`LOAD:${bytes}:bp,gn,gn ${this.t3},${b0.name}`);
                    }
                    else if (b0.type == this.identifier) {
                        // inst.push(`t3 <- ${this.findVar(b0.name).name}`);
                        if (this.findVar(b0.name).dataType != type) {
                            throw {
                                tokenNo: this.pos,
                                err: "type not matching buddy " + this.peek().varName
                            }
                        }

                        if (this.findVar(b0.name).access == "local") {
                            inst.push(`COPY:${bytes}:bp,bp,bp ${this.t3},${this.findVar(b0.name).address}`);
                        }
                        else if (this.findVar(b0.name).access == "param") {
                            inst.push(`COPY:${bytes}:bp,bp,bp ${this.t3},${this.findVar(b0.name).address}`);
                        }
                        else if (this.findVar(b0.name).access == "global") {
                            inst.push(`COPY:${bytes}:bp,gn,gn ${this.t3},${this.findVar(b0.name).address}`);
                        }
                        // inst.push(`COPY:${bytes} t3,${this.findVar(b0.name).address}`);
                    }
                    else if (b0.type == "use_ram") {
                        // inst.push(`t3 <- stack_pop()`);
                        inst.push(`POP_STACK:${bytes}:gn,gn,bp ${this.t3}`);
                    }

                    // inst.push(`t1 <- ${opp}(t2,t3)`);
                    inst.push(`${getOppName(opp)}:${bytes}:bp,bp,bp ${this.t2},${this.t3},${this.t1}`);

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
                        // if (!this.findVar((variable) => { return variable.name == b0.name })?.address && b0.name) {
                        //     console.error("cannot use variable before initializing " + b0.name);
                        //     console.log(this.varTable);
                        //     return;
                        // }

                        // inst.push(`t2 <- ${b0.name ? this.findVar((variable) => { return variable.name == b0.name }).address : b0.value}`);
                        // inst.push(`t1 <- ${opp}(t1,t2)`);
                        if (b0.type == this.constant) {
                            // inst.push(`t2 <- ${b0.name}`);
                            inst.push(`LOAD:${bytes}:bp,bp,bp ${this.t2},${b0.name}`)
                        }
                        else if (b0.type == this.identifier) {
                            // inst.push(`t2 <- ${this.findVar(b0.name).name}`);
                            if (this.findVar(b0.name).dataType != type) {
                                throw {
                                    tokenNo: this.pos,
                                    err: "type not matching buddy " + this.peek().varName
                                }
                            }

                            if (this.findVar(b0.name).access == "local") {
                                inst.push(`COPY:${bytes}:bp,bp,bp ${this.t2},${this.findVar(b0.name).address}`);
                            }
                            else if (this.findVar(b0.name).access == "param") {
                                inst.push(`COPY:${bytes}:bp,bp,bp ${this.t2},${this.findVar(b0.name).address}`);
                            }
                            else if (this.findVar(b0.name).access == "global") {
                                inst.push(`COPY:${bytes}:bp,gn,gn ${this.t2},${this.findVar(b0.name).address}`);
                            }
                            // inst.push(`COPY:${bytes} t2,${this.findVar(b0.name).address}`);
                        }
                        else if (b0.type == "use_ram") {
                            // inst.push(`t2 <- stack_pop()`);
                            inst.push(`POP_STACK:${bytes}:gn,gn,bp ${this.t2};`);
                        }
                        // inst.push(`t2 <- ${b0.name}`);
                        // inst.push(`t1 <- ${opp}(t1,t2)`);
                        inst.push(`${getOppName(opp)}I:${bytes}:bp,bp,bp ${this.t1},${this.t2};`)

                        pT1 = 0;

                        temp_stack.push({ type: 'use_ram', name: "stack_pop()" });
                    }
                    if (pT1 == 2) {
                        let a0 = temp_stack.pop();
                        let b0 = t1;
                        temp_stack.pop()

                        // cleck err
                        // if (!this.findVar((variable) => { return variable.name == a0.name })?.address && a0.name) {
                        //     console.error("cannot use variable before initializing " + a0.name);
                        //     console.log(this.varTable);
                        //     return;
                        // }

                        // inst.push(`t2 <- ${a0.name ? this.findVar((variable) => { return variable.name == a0.name }).address : a0.value}`);
                        // inst.push(`t1 <- ${opp}(t2, t1)`);
                        if (a0.type == this.constant) {
                            // inst.push(`t2 <- ${a0.name}`);
                            inst.push(`LOAD:${bytes}:bp,gn,gn ${t2},${a0.name};`)
                        }
                        else if (a0.type == this.identifier) {
                            // inst.push(`t2 <- ${this.findVar(a0.name).name}`);
                            if (this.findVar(a0.name).dataType != type) {
                                throw "type not matching buddy " + this.peek().varName

                            }

                            if (this.findVar(a0.name).access == "local") {
                                inst.push(`COPY:${bytes}:bp,bp,bp ${this.t2},${this.findVar(a0.name).address}`);
                            }
                            else if (this.findVar(a0.name).access == "param") {
                                inst.push(`COPY:${bytes}:bp,bp,bp ${this.t2},${this.findVar(a0.name).address}`);
                            }
                            else if (this.findVar(a0.name).access == "global") {
                                inst.push(`COPY:${bytes}:bp,gn,gn ${this.t2},${this.findVar(a0.name).address}`);
                            }
                            // inst.push(`COPY:${bytes} t2,${this.findVar(a0.name).address}`);
                        }
                        else if (a0.type == "use_ram") {
                            // inst.push(`t2 <- stack_pop()`);
                            inst.push(`POP_STACK:${bytes}:gn,gn,bp ${this.t2}`);
                        }
                        // inst.push(`t2 <- ${a0.name}`);
                        // inst.push(`t1 <- ${opp}(t2, t1)`);
                        inst.push(`${getOppName(opp)}I:${bytes}:bp,bp,bp ${this.t2},${this.t1};`)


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

                        // inst.push(`stack_push(t1)`);
                        inst.push(`PUSH_STACK:${bytes}:bp,gn,gn ${this.t1};`);
                        isT1Occupied = false;
                        pT1 = 0;

                    }

                }



            }

            console.log("printing instruction se")
            console.log(inst)

            return inst;
        }

        let getExpressionStack = () => {


            let arr = [];
            let printPostorder = (expTree, parentExpTree) => {

                if (!parentExpTree) {
                    console.log("undefined exp tree")
                }



                if (!expTree.right && !expTree.left) {
                    if (!expTree.main.name) {
                        console.log("returning undefined")
                    }
                    return expTree.main;

                }

                let left = (printPostorder(expTree.left, expTree));
                if (left) {
                    arr.push(left);
                }
                let right = (printPostorder(expTree.right, expTree));
                if (right) {
                    arr.push(right)
                }
                arr.push(expTree.main)

            }

            printPostorder(this.peek().expression);

            return arr;
        }

        if (this.findVar(this.peek().varName)) {
            refrenceVar = this.findVar(this.peek().varName);
        } else {
            console.log("finding variable in var table ")
            console.log(this.peek())
            console.log(this.varTable)
            throw "cannot assign to veriable without defining "
        }

        if (refrenceVar.dataType == "int") {

            console.log("printing the peek()")
            console.log(this.peek())
            console.log(this.peek().expression?.main.name)

            const variable = {
                name: this.peek().varName,
                constDeclr: (this.peek().expression?.left == null && this.peek().expression?.right == null) ? (parseInt(this.peek().expression?.main.name) ? this.peek().expression?.main.name : null) : null,
                varDeclr: (this.peek().expression?.left == null && this.peek().expression?.right == null) ? (!parseInt(this.peek().expression?.main.name) ? this.peek().expression?.main : null) : null,
                expression: (this.peek().expression?.left != null || this.peek().expression?.right != null) ? this.peek().expression : null,
                size: 4,
                dataType: "int",
                address: refrenceVar.address
            };

            console.log("printing the variables")
            console.log(variable)

            const writeAccess = (this.findVar(variable.name).access == "global" ? "gn" : "bp");


            if (variable.constDeclr) {
                // this.pushInst(`PUSH_STACK_D:4 ${variable.constDeclr}`)
                this.pushInst(`LOAD:4:${writeAccess},bp,bp ${variable.address},${variable.constDeclr}`)
            }
            else if (variable.varDeclr) {
                console.log("printing the variables present in the compiler")
                console.log(this.varTable)
                console.log("finding the element" + " " + variable.varDeclr.name)

                const readAccess = (this.findVar(variable.varDeclr.name).access == "global" ? "gn" : "bp");

                this.pushInst(`COPY:4:${writeAccess},${readAccess},${readAccess} ${variable.address},${this.findVar(variable.varDeclr.name).address}`)

                // console.log(this.findVar(variable.varDeclr.name))
                // this.pushInst(`COPY:4 ${variable.address},${this.findVar(variable.varDeclr.name).address}`)
            }
            else if (variable.expression) {
                let executionStack = getExpressionStack(this.peek().expression);
                // console.log(executionStack)
                let expInst = (getAssemblyForExpStack(executionStack, 4, "int"));
                this.pushInst(expInst)
                // this.pushInst(`PUSH_STACK_R:4 t1;`)
                this.pushInst(`COPY:4:${writeAccess},bp,bp ${variable.address},${this.t1};`)
                // console.log("done")
            }



            // console.log(this.instructions)
            // console.log("passoing to consumer")
            this.consume();


        }
        else if (refrenceVar.dataType == "short") {

            console.log("printing the peek()")
            console.log(this.peek())

            const variable = {
                name: this.peek().varName,
                constDeclr: (this.peek().expression?.left == null && this.peek().expression?.right == null) ? (parseInt(this.peek().expression?.main.name) ? this.peek().expression?.main.name : null) : null,
                varDeclr: (this.peek().expression?.left == null && this.peek().expression?.right == null) ? (!parseInt(this.peek().expression?.main.name) ? this.peek().expression?.main : null) : null,
                expression: (this.peek().expression?.left != null || this.peek().expression?.right != null) ? this.peek().expression : null,
                size: 2,
                dataType: "int",
                address: refrenceVar.address
            };

            console.log("printing the variables")
            console.log(variable)

            const writeAccess = (this.findVar(variable.name).access == "global" ? "gn" : "bp");

            if (variable.constDeclr) {
                this.pushInst(`LOAD:2:${writeAccess},gn,gn ${variable.address},${variable.constDeclr}`)
            }
            else if (variable.varDeclr) {
                console.log("printing the variables present in the compiler")
                console.log(this.varTable)
                console.log("finding the element" + " " + variable.varDeclr.name)
                console.log(this.findVar(variable.varDeclr.name))

                const readAccess = (this.findVar(variable.varDeclr.name).access == "global" ? "gn" : "bp");

                this.pushInst(`COPY:2:${writeAccess},${readAccess},${readAccess} ${variable.address},${this.findVar(variable.varDeclr.name).address}`)
            }
            else if (variable.expression) {
                let executionStack = getExpressionStack(this.peek().expression);
                // console.log(executionStack)
                let expInst = (getAssemblyForExpStack(executionStack, 2, "short"));
                this.pushInst(expInst)
                // this.pushInst(`COPY:2:${writeAccess},gn,gn ${refrenceVar.address},t1;`)
                this.pushInst(`COPY:2:${writeAccess},bp,bp ${refrenceVar.address},${this.t1};`)
                // console.log("done")
            }



            // console.log(this.instructions)
            // console.log("passoing to consumer")
            this.consume();


        }
        else if (refrenceVar.dataType == "byte") {

            console.log("printing the peek()")
            console.log(this.peek())

            const variable = {
                name: this.peek().varName,
                constDeclr: (this.peek().expression?.left == null && this.peek().expression?.right == null) ? (parseInt(this.peek().expression?.main.name) ? this.peek().expression?.main.name : null) : null,
                varDeclr: (this.peek().expression?.left == null && this.peek().expression?.right == null) ? (!parseInt(this.peek().expression?.main.name) ? this.peek().expression?.main : null) : null,
                expression: (this.peek().expression?.left != null || this.peek().expression?.right != null) ? this.peek().expression : null,
                size: 1,
                dataType: "int",
                address: refrenceVar.address
            };

            console.log("printing the variables")
            console.log(variable)

            const writeAccess = (this.findVar(variable.name).access == "global" ? "gn" : "bp");

            if (variable.constDeclr) {
                this.pushInst(`LOAD:1:${writeAccess},gn,gn ${variable.address},${variable.constDeclr}`)
            }
            else if (variable.varDeclr) {
                console.log("printing the variables present in the compiler")
                console.log(this.varTable)
                console.log("finding the element" + " " + variable.varDeclr.name)
                console.log(this.findVar(variable.varDeclr.name))

                const readAccess = (this.findVar(variable.varDeclr.name).access == "global" ? "gn" : "bp");

                this.pushInst(`COPY:1:${writeAccess},${readAccess},${readAccess} ${variable.address},${this.findVar(variable.varDeclr.name).address}`)
            }
            else if (variable.expression) {
                let executionStack = getExpressionStack(this.peek().expression);
                // console.log(executionStack)
                let expInst = (getAssemblyForExpStack(executionStack, 1, "byte"));
                this.pushInst(expInst)
                // this.pushInst(`COPY:1:${writeAccess},gn,gn ${refrenceVar.address},t1;`)
                this.pushInst(`COPY:1:${writeAccess},bp,bp ${refrenceVar.address},${this.t1};`)
                // console.log("done")
            }



            // console.log(this.instructions)
            // console.log("passoing to consumer")
            this.consume();


        }
        else {
            throw "cannot read the element data type " + JSON.stringify(refrenceVar) + `
            func var table : ${JSON.stringify(this.varTable)}
            global var table : ${JSON.stringify(this.globalVarTable)}
            `
        }
    }
}




// let data = tokenize(`

// int demo(int param1){
//     int a = 10 ;
//     int b = a ;
//     b = a ;
// }

//     `)

// let parser = new Parser(data);
// console.log(JSON.stringify(parser.parseProgram(), null, 2))



// let backend = new AnnubisFuncBackend(
// {
//       "type": "function_declaration",
//       "funcName": "demo",
//       "rtnType": "int",
//       "params": [
//         {
//           "name": "param1",
//           "dataType": "int",
//           "type": "IDENTIFIERS"
//         }
//       ],
//       "block": {
//         "type": "Block",
//         "body": [
//           {
//             "type": "var_declaration",
//             "dataType": "int",
//             "varName": "a",
//             "expression": {
//               "main": {
//                 "name": "10",
//                 "type": "CONSTANTS"
//               },
//               "left": null,
//               "right": null
//             }
//           },
//           {
//             "type": "var_declaration",
//             "dataType": "int",
//             "varName": "b",
//             "expression": {
//               "main": {
//                 "name": "a",
//                 "type": "IDENTIFIERS"
//               },
//               "left": null,
//               "right": null
//             }
//           },
//           {
//             "type": "var_assignment",
//             "varName": "a",
//             "expression": {
//               "main": {
//                 "name": "param1",
//                 "type": "IDENTIFIERS"
//               },
//               "left": null,
//               "right": null
//             }
//           },
//           {
//             "type": "var_assignment",
//             "varName": "b",
//             "expression": {
//               "main": {
//                 "name": "a",
//                 "type": "IDENTIFIERS"
//               },
//               "left": null,
//               "right": null
//             }
//           },
//           {
//             "type": "var_declaration",
//             "dataType": "short",
//             "varName": "demo",
//             "expression": {
//               "main": {
//                 "name": "param1",
//                 "type": "IDENTIFIERS"
//               },
//               "left": null,
//               "right": null
//             }
//           }
//         ]
//       }
//     }

// );

// backend.genAssembly();

// console.log("passed")
// console.log(backend.instructions)