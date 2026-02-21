
const TokenSpec = {
    // language keywords
    keywords: [
        "int", "short", "let", "var", "if", "else", "while", "for", "byte",
        "function", "return", "class", "object", "new", "true", "false", "null"
    ],

    // operator tokens
    operators: [
        "+", "-", "*", "/", "%", "=", "==", "!=", ">=", "<=", ">", "<",
        "&&", "||", "!", ".", "++", "--","&","|","<<",">>"
    ],

    // punctuation / grouping
    punctuation: [
        "(", ")", "{", "}", "[", "]", ";", ",", ":", "?"
    ],

    // strings
    strings: [],

    // constant
    constants: [],

    identifiers: []
};





let programm = [];


function getTokenPackage(word) {

    let returnVal = undefined;
    TokenSpec.keywords.forEach((val) => {
        if (val == word) {
            returnVal = ({ name: val, type: "KEYWORD" });
        }
    })
    TokenSpec.operators.forEach((val) => {
        if (val == word) {
            returnVal = ({ name: val, type: "OPERATOR" });
        }
    })
    TokenSpec.punctuation.forEach((val) => {
        if (val == word) {
            returnVal = ({ name: val, type: "PUNCUATION" });
        }
    })
    if (returnVal) {
        return returnVal;
    }

    if (word.split("")[0] == `"` && word.split("")[word.split("").length - 1] == `"`) {
        return ({ name: word, type: "STRING" });
    }
    if (word.split("")[0] == `'` && word.split("")[2] == `'`) {
        return ({ name: word, type: "CHARACTER" });
    }
    if ((word.charCodeAt(0) >= 65 && word.charCodeAt(0) <= 122) || word.charCodeAt(0) == 95) {
        word.split("").forEach((val, ind) => {
            if (ind != 0) {
                if ((val.charCodeAt(0) >= 65 && val.charCodeAt(0) <= 122)) {

                }
                else {
                    return new Error("no such thing exist in the programming language");
                }
            }
        })

        return {
            name: word, type: "IDENTIFIERS"
        }
    }
    if ((word.charCodeAt(0) >= 48 && word.charCodeAt(0) <= 57)) {
        word.split("").forEach((val, ind) => {
            if (ind != 0) {
                if ((val.charCodeAt(0) >= 48 && val.charCodeAt(0) <= 57)) {

                }
                else {
                    return new Error("no such thing exist in the programming language");
                }
            }
        })

        return {
            name: word, type: "CONSTANTS"
        }
    }




}


let pushChar = "";
export function tokenize(line) {
    line = line.trim().split(";").join("").split("\n").join(" ");
    const tokens = [];

    let word = "";
    let stringCheck = false;
    line.split("").forEach(element => {


        if (element == `"`) {

            if (!stringCheck) {
                stringCheck = true;
            }
            else if (stringCheck) {
                stringCheck = false;

            }

        }

        if (stringCheck) {
            word += element;
            console.log(element)
            return;
        }
        else {


            // checking for double operator 
            if (TokenSpec.operators.find((val) => ((pushChar + element) == val))) {

                console.log("popint")
                tokens.pop();

                tokens.push({
                    name: (pushChar + element),
                    type: "OPERATOR"
                })
                word = "";
                pushChar = element;
                return;
            }

            // checking for double operator 
            if (TokenSpec.operators.find((val) => ((element) == val))) {

                let tokenPack = getTokenPackage(word);
                if (tokenPack) {
                    tokens.push(tokenPack);
                }

                tokens.push({
                    name: element,
                    type: "OPERATOR"
                })
                word = "";
                pushChar = element;
                return;
            }

            // checking for double operator 
            if (TokenSpec.punctuation.find((val) => ((element) == val))) {

                let tokenPack = getTokenPackage(word);
                if (tokenPack) {
                    tokens.push(tokenPack);
                }

                tokens.push({
                    name: element,
                    type: "PUNCUATION"
                })
                word = "";
                pushChar = element;
                return;
            }




            if (element == " ") {
                console.log(word)
                // tokens.push(word)


                let tokenPack = getTokenPackage(word);
                if (tokenPack) {
                    tokens.push(tokenPack);
                }



                word = "";
                return;
            }




            word += element;
            pushChar = element;
        }

    });

    console.log(tokens)
    // variables
    // if (varTypes[line.split(" ")[0]]) {
    //     // Split into 3 logical parts: datatype, identifier, (optional) assignment
    //     const assignIndex = line.indexOf("=");
    //     let beforeAssign = assignIndex !== -1 ? line.slice(0, assignIndex) : line;
    //     let expression = assignIndex !== -1 ? line.slice(assignIndex + 1).trim() : null;

    //     // normalize spaces
    //     beforeAssign = beforeAssign.replace(/\s+/g, " ").trim();
    //     const parts = beforeAssign.split(" ");


    //     // datatype token → ex: int, float, string
    //     if (parts[0]) {
    //         tokens.push({ type: "DATATYPE", value: parts[0] });
    //     }

    //     // variable name token
    //     if (parts[1]) {
    //         tokens.push({ type: "IDENTIFIER", value: parts[1] });
    //     }

    //     // assignment operator "="
    //     if (assignIndex !== -1) {
    //         tokens.push({ type: "ASSIGN", value: "=" });
    //     }

    //     // RHS — detect type
    //     if (expression !== null) {
    //         if (/^[0-9]+$/.test(expression)) {
    //             tokens.push({ type: "NUMBER_LITERAL", value: Number(expression) });
    //         } else {
    //             tokens.push({ type: "EXPRESSION", value: expression }); // full expression
    //         }
    //     }
    // }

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


// tokenize("let z = a+b+(c*d+d*e);")
// tokenize("z<=")
