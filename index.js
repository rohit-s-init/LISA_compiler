let express = require("express");
let fs = require("node:fs/promises");
const { tokenize } = require("./LexicalAnalysis");
const { default: Parser } = require("./parser");
const { AnnubisBackend } = require("./AnnubisBackend");
const { default: asmtobin } = require("./asmtobin");
const path = require("node:path");
let app = express()

const folderPath = './Repo'; // Relative or absolute path


// read files from folder
// fs.readdir(path.join(__dirname,"./Repo")).then(val=>{
//     console.log(val);
// });

// read file
// fs.readFile("./Repo/code.hex","utf8").then(val=>{
//     console.log(val);
// })

app.use(express.static("public"))

app.use(express.json())



app.get("/getfilesnames", (req, res) => {
    fs.readdir(path.join(__dirname, "./Repo")).then(val => {
        res.send(JSON.stringify({
            repo: val
        }))
    });
})

app.post("/readFile", express.text(), (req, res) => {
    console.log(JSON.parse(req.body));
    // read file
    fs.readFile("./Repo/" + JSON.parse(req.body).fileName, "utf8").then(val => {
        console.log(val);
        res.send(val);
    }).catch((err) => {
        res.send("error in reading file");
        console.log(err);
    })
})

app.post("/savefile", express.text(), (req, res) => {
    console.log(JSON.parse(req.body));
    // read file
    fs.writeFile(path.join(__dirname, "Repo//" + JSON.parse(req.body).fileName), JSON.parse(req.body).data).then((val) => {
        console.log("pass")
        console.log(JSON.stringify(val))
        res.send("pass")
    }).catch(err => {
        console.log(JSON.stringify(err));
    })
})

app.post("/createfile", express.text(), (req, res) => {
    let fileName = JSON.parse(req.body).fileName;
    fs.appendFile(path.join(__dirname, "Repo", `${fileName}`), "");
    res.send({ status: "pass" })
})

app.post("/run", express.text(), (req, res) => {
    let fileName = JSON.parse(req.body).fileName;

    fs.readFile("./Repo/" + fileName, "utf8").then(data => {
        console.log(data);


        let parser = new Parser(tokenize(data));


        try {
            let parseTree = (parser.parseProgram());
            console.log(parseTree.body);
            let backend = new AnnubisBackend(parseTree.body);
            console.log("parse tree body is here")
            console.log(parseTree.body);
            backend.genAssembly();
            console.log("----------------------------------------------printing the instructions")
            console.log(backend.instructions)
            const assembly = backend.instructions;
            console.log("writting hex")
            const hex = asmtobin(assembly).join("\n");
            // console.log(hex);


            fs.writeFile(path.join(__dirname, "Repo", `${fileName.split(".")[0]}.lasm`), assembly.join("\n"));
            fs.writeFile(path.join(__dirname, "Repo", `${fileName.split(".")[0]}.hex`), "v2.0 raw\n" + hex);

            res.send(JSON.stringify({
                assembly: assembly,
                hex: hex
            }));

        } catch (error) {
            console.log(error)
            let errLine = (getErrorLineFromToken(error.tokenNo));
            res.send(JSON.stringify({
                error: ("Error : " + error + "\n" + errLine)
            }));
        }



    }).catch((err) => {
        res.send("error in reading file");
        console.log(err);


    })

    // read file
    fs.writeFile(path.join(__dirname, "Repo//" + JSON.parse(req.body).fileName), JSON.parse(req.body).data).then((val) => {
        console.log("pass")
        console.log(JSON.stringify(val))
        res.send("pass")
    }).catch(err => {
        console.log(JSON.stringify(err));
    })
})

app.post("/save", (req, res) => {
    console.log(req.body)
    let data = req.body;

    let str = "v2.0 raw\n" + data.hexData.join("\n");

    console.log(str)

    fs.writeFile("code.hex", str).then((val) => {
        console.log("pass")
        console.log(JSON.stringify(val))
        res.send("pass")
    }).catch(err => {
        console.log(JSON.stringify(err));
    })

})


app.post("/compile", (req, res) => {
    console.log(req.body)
    let data = req.body;

    let parser = new Parser(tokenize(data.code));
    let lineTokenMatrix = [];
    data.code.split(";").join("").split("\n").forEach(element => {
        lineTokenMatrix.push({
            line: element,
            tokens: tokenize(element).length + 1
        })
    });
    console.log(lineTokenMatrix)
    function getErrorLineFromToken(tokenNo) {
        let totalTokensNo = 0;
        for (let i = 0; i < lineTokenMatrix.length; i++) {
            console.log(totalTokensNo + "," + tokenNo)

            if ((totalTokensNo + lineTokenMatrix[i].tokens) >= tokenNo) {
                console.log("returning token")
                return ("line no " + i + " : " + lineTokenMatrix[i].line);
            }

            totalTokensNo += lineTokenMatrix[i].tokens;
        }
    }

    try {
        let parseTree = (parser.parseProgram());
        let backend = new AnnubisBackend(parseTree.body);
        console.log(parseTree.body);
        backend.genAssembly();
        console.log("----------------------------------------------printing the instructions")
        console.log(backend.instructions)
        const assembly = backend.instructions;
        const hex = asmtobin(assembly).join("\n");
        res.send(JSON.stringify({
            assembly: assembly,
            hex: hex
        }));

    } catch (error) {
        console.log(error)
        let errLine = (getErrorLineFromToken(error.tokenNo));
        res.send(JSON.stringify("Error : " + error + "\n" + errLine));
    }


})





app.listen(9600, () => {
    console.log("editor launched at localhost:9600")
})