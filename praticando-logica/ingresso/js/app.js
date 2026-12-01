let pista = 100;
let cadeiraSuperior = 200;
let cadeiraInferior = 400;

function comprar() {
    //Pegar valor quantidade
    let quantidade = parseInt(document.getElementById('qtd').value);
    //selecionar o tipo
    let selecionarLugar = document.getElementById('tipo-ingresso').value;

    //Usuario seleciona o tipo de lugar, subtraia no total;
    if (selecionarLugar == 'pista') {
        //verificador de quantidade disponivel
        if (pista < quantidade) {
            alert('A quantidade solicitada é maior que a disponível! ');
        } else {
            pista -= quantidade;
        }
    } else if (selecionarLugar == 'inferior') {
        if (cadeiraInferior < quantidade) {
            alert('A quantidade solicitada é maior que a disponível! ');
        } else {
            cadeiraInferior -= quantidade;
        }
    } else {
        if (cadeiraSuperior < quantidade) {
            alert('A quantidade solicitada é maior que a disponível! ');
        } else {
            cadeiraSuperior -= quantidade;
        }
    }

    //coletar o html e mudar exibição concatenando
    let valorTotalPista = document.getElementById('qtd-pista');
    valorTotalPista.innerHTML = `${pista}`;
    let valorTotalCadeiraSuperior = document.getElementById('qtd-superior');
    valorTotalCadeiraSuperior.innerHTML = `${cadeiraSuperior}`;
    let valorTotalCadeiraInferior = document.getElementById('qtd-inferior');
    valorTotalCadeiraInferior.innerHTML = `${cadeiraInferior}`;
}
