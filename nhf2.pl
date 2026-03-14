:- use_module(library(ordsets)).
:- use_module(library(lists)).
:- use_module(library(between)).

%Létrehozza a kezdeti táblát, majd elindítja a szűkítési ciklust.
tekercs(FL, MxOut):-
    kezdotabla(FL, MxIn),
    phase1(FL, MxIn, MxOut).

%A fő szükjtő algoritmusokat hivja, ha egyik nem adott eredményt vagy nem változtatott a mátrixon megy a következőre
%Ha végigpróbálta mindhárom szükitést
phase1(FL, MxInput, MxResult):-
    %Ismert elemen alapulo
    ismert_szukites(FL, MxInput, MxTemp),
    MxTemp \= MxInput,
    !,
    MxTemp \= [],
    phase1(FL, MxTemp, MxResult).

phase1(FL, MxInput, MxResult):-
    %szamok szamossaga alapjan szukit
    kizarasos_szukites(FL, MxInput, MxTemp),
    MxInput \= MxTemp,
    !,
    MxTemp \= [],
    phase1(FL, MxTemp, MxResult).

phase1(FL, MxInput, MxResult):-
    %A csigavonal alapjan szukit
    mxtekercs_szukites(FL, MxInput, MxTemp),
    MxTemp\=[],
    (MxInput \= MxTemp -> 
        phase1(FL, MxTemp, MxResult)
    ; 
        phase2(FL, MxTemp,MxResult)
    ).

%A masodik fazis ellenorzi hogy megodast kaptunk-e, ha nem megy tovabb a harmadikba
phase2(_,Mx0, Mx0):-
   megoldas_e(Mx0),
   !.
phase2(FL,Mx0, Mx1):-
    phase3(FL,Mx0, Mx1).

%megoldas akkor lesz ha a mx minden cellaja egyelemu
megoldas_e(Mx) :-
    maplist(row_ok, Mx). 

%Az egyelemuseget eleg sorokon ellenorizni
row_ok(Row) :-
    maplist(cell_ok, Row).

%Cella akkor lesz megoldas, ha egyelemu, vagy nem lista csak integer
cell_ok(Domain) :-
    integer(Domain), !.
cell_ok(Domain) :-
    is_list(Domain),
    length(Domain, 1), !.

%Ha nincs megoldas a masodik fazisban akkor el kell ágazni
%Elagazast pedig a nem egy elemu listanal kapunk, ugy hogy lefixaljuk egyenkent az elemeit es visszaterunk az elso fazisra vele
phase3(FL, MxI, MxO) :-
    % valasztasi_pont(MxI, R, C, List),
    valasztasi_pont_optimalis(MxI,R,C,List),
    member(Ertek, List), %Kihasznalom hogy a member kepes visszafele is mukodni, tehat listabol egyenkent elemeket kinyerni
    set_constraints([i(R,C,Ertek)],MxI,MxFixed),
    phase1(FL,MxFixed,MxO).

%legelso elagazasi pontot talal
% valasztasi_pont(Mx, R, C, List) :-
%     length(Mx, N),
%     between(1, N, R),
%     nth1(R, Mx, Row), 
%     mybetween(1, N, C),
%     nth1(C, Row, List),
%     s_list(List),
%     length(List, L),
%     L >= 2,
%     !.

%legrovidebb elagazasi pontot talal
valasztasi_pont_optimalis(Mx, R, C, List) :-
    findall(
        {L, R_found, C_found, D_found}, 
        (   
            length(Mx, N), between(1, N, R_found), nth1(R_found, Mx, Row), 
            between(1, N, C_found), nth1(C_found, Row, D_found),
            is_list(D_found),
            length(D_found, L), 
            L >= 2
        ),
        Points
    ),
    
    Points \= [],
    sort(Points, SortedPoints),
    SortedPoints = [{_, R, C, List}|_].
%___________________________________________________________________________________________________________________________________________________________
%letrehoz egy NxN-es mátrixot minden celláját feltolti szabalyok szerint
kezdotabla(szt(N, M, Adott), Mx) :-
    (N > M -> generate_range(0, M, Range);
     N = M -> generate_range(1, M, Range)),
    length(Row, N),
    maplist(=(Range), Row),       
    length(MxI, N),
    maplist(=(Row), MxI),         
    set_constraints(Adott, MxI, Mx).

% soronkent a megadott feladvanyleiro alapjan fixalja a megkoteseket
set_constraints([], Mx, Mx).
set_constraints([i(R, C, E)|Rest], MxI, MxO) :-
    get_row(MxI, R, Row),
    replace_list_with_element(C, Row, [E], RowO),
     set_row(MxI, R, RowO, MxNext),
    set_constraints(Rest, MxNext, MxO).

generate_range(S, M, []) :-
    S > M, !.
generate_range(S, M, [S|Rest]) :-
    S =< M,
    S1 is S + 1,
    generate_range(S1, M, Rest).
%___________________________________________________________________________________________________________________________________________________________

%elinditja a tényleges szukitest es biztositja hogy csak akkor kapunk megoldast ha a matrix valtozott
ismert_szukites(szt(N, M, _), Mx0, Mx) :-
    ismert_szukites(N, M, Mx0, Mx),
    Mx0 \= Mx.

%Maga a rekurziv szukites, mely figyeli azt is hogy ha ures mátrixot kapunk 
ismert_szukites(N, M, MxI, MxO) :-
    (szukitest_valaszt(N, M, MxI, MxNext) ->
        (MxNext = [] -> MxO = [];
         MxI = MxNext -> MxO = MxI;
         ismert_szukites(N, M, MxNext, MxO)
        )
    ;
        MxO = MxI).

% a szukites inentol attol fugg majd hogy milyen egyelemu istat talaltunk
szukitest_valaszt(N, M, MxI, MxO) :-
    find_single_domain(N, MxI, R, C, E),
    !,
    values(E, E_val),
    (E_val > 0 -> szukites_number(MxI, R, C, E_val, MxO);
     E_val = 0 -> szukites_zero(N,M,MxI, R, C, MxO)).

%pozitiv szam eseten a szukites csak arra figyel, hogy ne legyen majd uresen marado lista
szukites_number(MxI, R, C, E_val, MxO) :-
    get_col(MxI, C, ColIn),
    ( remove_values(ColIn, 1, R, E_val, NewCol) -> %ha sikeres az eltavolitas az oszlopban
        set_col(MxI, C, NewCol, MxTemp),
        get_row(MxTemp, R, RowIn),
        ( remove_values(RowIn, 1, C, E_val, NewRow) ->  %ha sikeres az eltavolitas a sorban
            replace_list_with_element(C, NewRow, E_val, FinalRow),
            set_row(MxTemp, R, FinalRow, MxO)
        ;
            MxO = [] %ha a sorban nem sikeres
        )
    ;
        MxO = [] %ha az oszlopban nem sikeres
    ).

%A szukites nulla eseten mas mivel a nullak szamat is kell figyelni nem csak arra, hogy a lista ne maradjon uresen
%A megtalalt nulla listat egybol 
szukites_zero(N, M, MxI, R, C, MxO) :-
    Z is N - M,
    get_row(MxI, R, RowIn),
    maplist(replace_zero, RowIn, RowTemp), 
    count_an_Element(RowTemp,0, ZeroCountR),
    
    (ZeroCountR > Z -> MxO = []; %ha tul sok nulla van nincs megoldas
     ZeroCountR = Z -> maplist(delete_zero_if_list, RowTemp, FinalRow); 
     FinalRow = RowTemp),

    get_col(MxI, C, ColIn),
    maplist(replace_zero, ColIn, ColTemp), 
    count_an_Element(ColTemp,0, ZeroCountC),
    
    (ZeroCountC > Z -> MxO = []; %ha tul sok nulla van nincs megoldas
     ZeroCountC = Z -> maplist(delete_zero_if_list, ColTemp, FinalCol); 
     FinalCol = ColTemp),

%uj sor es oszlop behelyetesitese
    (MxO == [] -> true;
     set_row(MxI, R, FinalRow, MxTemp),
     set_col(MxTemp, C, FinalCol, MxFinal),
     MxO = MxFinal
    ).

% megtalalja az elso egyelemu listat
find_single_domain(N, Mx, R, C, E) :-
    between(1, N, R),
    nth1(R, Mx, Row),
    between(1, N, C),
    nth1(C, Row, E),
    is_single_domain(E).

%egyelemu lista-e
is_single_domain([_]).

values(E, E) :- integer(E), !.
values([E], E) :- !.

%Adott indexen levo elemen kivul minden mast eltavolit egy listak listajabol
remove_values([], _, _, _, []).
remove_values([EIn|RestIn], Idx, IndexToSkip, Value, [EOut|RestOut]) :-
    % Ha az eltavokitando azon az indexen van amit meg kell tartani
    (Idx = IndexToSkip ->EOut = EIn;
    %Ha máshol van
        delete_from_list(EIn, Value, EOut)),
    % kovetkezo resz
    I1 is Idx + 1,
    remove_values(RestIn, I1, IndexToSkip, Value, RestOut).

%Egy listasbol torol E elemet, itt ellenorzom, hogy a lista ures lett-e, ha az->fail
delete_from_list(In, E, Out) :-
    ( select(E, In, Remainder) ->
        %megvan es torlodott
        ( Remainder = [] -> fail             % Ha a maradek ures, ergo az egesz ures akkor fail
        ;Out = Remainder  % ha nem ures akkor a maradek jo
        );
        % E nincs a listaban 
        Out = In).

%Ugyanaz mint a felso csak nullasokra, hatekonysag miatt maradt
delete_zero_if_list(In, Out) :-
    (is_list(In)->(select(0, In, Remainder)
        -> Out = Remainder;
        Out =In); 
        Out =In).

%Egy tartomanyban nullasokat szamol
count_zeros([], 0).
count_zeros([H|T], N) :- 
    count_zeros(T, N0),
    ( H = 0 -> 
        N is N0 + 1 
    ; 
        N = N0 
    ).

replace_zero(0, 0) :- !.
replace_zero([0], 0) :- !.
replace_zero(ListIn, ListIn).

%___________________________________________________________________________________________________________________________________________________________
kizarasos_szukites(szt(N,M,_),MxI,MxO):-
    (
    szukites_elokeszit(N,M,MxI,MxO) %sorra
    ;
    flip_mx(MxI,TrMx), 
    szukites_elokeszit(N,M,TrMx,MxOT), %oszlopra
    flip_mx(MxOT, MxO)),
    !.
%A tényleges szukites elolepeseit vegzi
szukites_elokeszit(N,M,MxI,MxO):-
    Z is N-M, %Nullasok max szama
    between(1,N,RowCnt),
    get_row(MxI,RowCnt,Row),
    my_flatten(Row,FlatRow), 
    between(0,M,E),
    count_an_Element(FlatRow,E,Cnt),
    szukites_tenyleges(E,Z,Cnt,Row,MxI,MxO,RowCnt).

szukites_tenyleges(E,_,Cnt,_,_,MxO,_):-
    E>0, Cnt=0,
    MxO=[].
szukites_tenyleges(E,Z,Cnt,_,_,MxO,_):-
    E=0,Cnt<Z,
    MxO=[].
szukites_tenyleges(E,_,Cnt,Row,MxI,MxO,RowCnt):-
    E>0, Cnt=1,
    find_index(Row,E,_),
    replace(Row,E,RowO),
    replace_row(RowCnt,RowO,MxI,MxO).

szukites_tenyleges(E,Z,Cnt,Row,MxI,MxO,RowCnt):-
    E=0, Cnt=Z,
    find_index(Row,E,_),
    replace(Row,E,RowO),
    replace_row(RowCnt,RowO,MxI,MxO).

%Egy elem szamossaga egy listaban
count_an_Element([],_,0).
count_an_Element([E|T],E,Count):-
    !,
    count_an_Element(T,E,C1),
    Count is C1+1.
count_an_Element([_|T],E,Count):-
    count_an_Element(T,E,Count).

%Megtalalja egy sorban azokat a tartomanyoknak az indexet amiben E benne van
%Elozo verzioban hasznalt replace-hez, marad itt is
%Mert ha kiveszem megszunik annak az ellenorzese hogy szukseges-e szukiteni
find_index([H|_], E,1) :-
     member(E, H).
find_index([_|Rem],E,I) :-
    find_index(Rem, E,Idx),
    I is Idx + 1.

%Listaban minden olyan listát [e]-re cserel ahol csak E szerepel
replace([],_,[]).
replace([Head|Tail], E, [[E]|OutTail]) :-
    member(E,Head),
    !,
   replace(Tail,E,OutTail).
replace([Head|Tail], E, [Head|OutTail]) :-
    replace(Tail,E,OutTail).


%___________________________________________________________________________________________________________________________________________________________

%a fo szukitesi hivas elorefele es visszafele is a fel es letekeresekkel egyutt
mxtekercs_szukites(FL, MxI, MxO) :-
    length(MxI,N),
    mx_roll(FL,MxI,Tekercs),
    tekercs_szukites(FL, Tekercs, Szukitett),
    tekercs_szukites_visszafele(FL, Szukitett, VSzukitett),
    test_visszateker(N,VSzukitett,MxO).

%elore iranyulo szukites megkezdese
tekercs_szukites(szt(_,M,_),Mx,SzTV):-
    convert_to_list(Mx,MxL),
    UP=[M],
    szukites(MxL,M,UP,[],MO),
    reverse(MO,SzTV),
    !.


szukites([], _, _, Acc, Acc).
szukites([H|T],M,UP,Acc,MO):-
    up_next(UP,M,UPN),
    sorter(UPN,SUPN),
    list_to_ord_set(SUPN, CR_H),
    ord_add_element(CR_H, 0, CR_Nullaval),
    ord_intersection(CR_Nullaval,H,Hout),
    Hout\=[],
    (member(0, Hout) ->
        ord_subtract(Hout, [0], Hout_Pozitiv),
        ord_union(UP, Hout_Pozitiv, UPK)
    ;
        UPK= Hout
    ),
    szukites(T,M,UPK,[Hout|Acc],MO).

%listában szerepló értékek következo lehetseges erteket szamolja     
up_next([],_,[]).
up_next([M|T], M, [1|OutT]) :-
    up_next(T, M, OutT).
up_next([H|T],M,[H1|OutT]):-
    H<M,
    H1 is H+1,
    up_next(T,M,OutT).

%Ha a lista utolso eleme 1 azt elore hozza
sorter(InputList, OutputList) :-
    append(Rest, [1], InputList),
    !,
    OutputList = [1|Rest].
sorter(List, List).

%E-bol [E]
convert_to_list([], []).
convert_to_list([E | TV_Rest], [[E] | Done_Rest]) :-
    integer(E),
    !,
    convert_to_list(TV_Rest, Done_Rest).
convert_to_list([E | TV_Rest], [E | Done_Rest]) :-
    is_list(E),
    !,
    convert_to_list(TV_Rest, Done_Rest).

%[E]-bol E
convert_back([], _, []).
convert_back([H | H_Rest], [_ | TV_Rest], [SzTV_E | SzTV_Rest]) :-
    (H = [E] -> SzTV_E = E; 
    SzTV_E = H),
    convert_back(H_Rest, TV_Rest, SzTV_Rest).

%visszafele szukites elindito
tekercs_szukites_visszafele(szt(_,M,_), Mx, SzTV):-
    convert_to_list(Mx, MxL), 
    reverse(MxL, ReversedMxL), 
    UP=[1],
    szukites_visszafele(ReversedMxL, M, UP, [], MO),
    convert_back(MO, Mx, SzTV),
    !.

szukites_visszafele([], _, _, Acc, Acc).
szukites_visszafele([H|T],M,UP,Acc,MO):-
     up_prev(UP, M, UPN),
     sort_prev(UPN, SUPN), 
     list_to_ord_set(SUPN, CR_H),
     ord_add_element(CR_H, 0, CR_Nullaval),
     ord_intersection(CR_Nullaval, H, Hout),
     Hout \= [],
     (member(0, Hout) ->
     ord_subtract(Hout, [0], Hout_Pozitiv),
       ord_union(UP, Hout_Pozitiv, UPK) 
     ;
       UPK = Hout
     ),
         szukites_visszafele(T, M, UPK, [Hout|Acc], MO).

%listaban szereplo ertekek elozo ertekenek definialasa
up_prev([],_,[]).
up_prev([1|T], M, [M|OutT]) :-
    up_prev(T, M, OutT).
up_prev([H|T],M,[H1|OutT]):-
    H>1,
    H1 is H-1,
    up_prev(T,M,OutT).

%ha M a lista elejen van a vegere viszi
sort_prev([Head|Tail], ListOut) :-
    append(Tail, [Head], ListOut).


%___________________________________________________________________________________________________________________________________________________________
mx_roll(szt(N,_,_), Mx,Path):-
spiral_roller(Mx, N, 1, 1, [], Path_Coords),
    lookup_variables(Mx, Path_Coords, Path).
 
lookup_variables(_, [], []).
lookup_variables(Mx, [{R, C}|Rest_Coords], [V|Rest_Values]) :-
  get_value(Mx, R, C, V), 
  lookup_variables(Mx, Rest_Coords, Rest_Values).


% MX-bol feltekert spiral
spiral_roller(_, N, _, _,Path, Path) :- N =< 0, !.
spiral_roller(_, 1, I, J,Acc, Path) :- !, 
    append(Acc, [{I, J}], Path).
spiral_roller(Mx, N, I, J, Acc, Path) :-
    N > 1,
    spiral_layer(Mx, N, I, J, Layer_Coords, Inner_I, Inner_J),
    append(Acc, Layer_Coords, New_Acc),
    N_next is N - 2,
    spiral_roller(Mx, N_next, Inner_I, Inner_J,New_Acc, Path).

%egy layer bal saroktol vissza bal sarokig tart es 4 linebol all
spiral_layer(_, 1, I, J, [ {I, J} ], Inner_I, Inner_J) :- !, 
    Inner_I is I+1, Inner_J is J+1.
%Ha N<2 az utolso line ures marad mert nem kell felfele fordulni ujra
spiral_layer(_, 2, I, J, Layer_Coords, Inner_I, Inner_J) :-
    I_end is I + 1, J_end is J + 1,
    I_start_R2 is I + 1,
    J_end_R3 is J_end - 1, 
    generate_line(I, J, I, J_end, [], R1), 
    generate_line(I_start_R2, J_end, I_end, J_end, [], R2), 
    generate_line(I_end, J_end_R3, I_end, J, [], R3), 
    R4 = [], 
    
    append(R1, R2, Temp1),
	append(Temp1, R3, Temp2),
	append(Temp2, R4, Layer_Coords),
    Inner_I is I + 1,
    Inner_J is J + 1,
    !. 

spiral_layer(_, N, I, J, Layer_Coords, Inner_I, Inner_J) :-
    N > 2,
    I_end is I + N - 1,
    J_end is J + N - 1,

    I_start_R2 is I + 1,
    J_end_R3 is J_end - 1,
    I_start_R4 is I_end - 1,
    I_end_R4 is I + 1,

    % balrol jobbra
    generate_line(I, J, I, J_end, [], R1),
    % fentrol le
    generate_line(I_start_R2, J_end, I_end, J_end, [], R2),
    % jobbrol balra
    generate_line(I_end, J_end_R3, I_end, J, [], R3),
    % lentrol fel
    generate_line(I_start_R4, J, I_end_R4, J, [], R4),
    
    append(R1, R2, Temp1),
	append(Temp1, R3, Temp2),
	append(Temp2, R4, Layer_Coords),

    Inner_I is I + 1,
    Inner_J is J + 1.


generate_line(I_target, J_target, I_target, J_target, Acc, Line) :- 
    !, 
    reverse([{I_target, J_target}|Acc], Line).

%balról jobbra
generate_line(I, J, I_target, J_target, Acc, Line) :-
    I = I_target, J < J_target, !,
    J_next is J + 1,
    generate_line(I, J_next, I_target, J_target, [{I, J}|Acc], Line).

%fentről lefele
generate_line(I, J, I_target, J_target, Acc, Line) :-
    J = J_target, I < I_target, !,
    I_next is I + 1,
    generate_line(I_next, J, I_target, J_target, [{I, J}|Acc], Line).

%jobbról balra
generate_line(I, J, I_target, J_target, Acc, Line) :-
    I = I_target, J > J_target, !,
    J_next is J - 1,
    generate_line(I, J_next, I_target, J_target, [{I, J}|Acc], Line).

%lentről fel
generate_line(I, J, I_target, J_target, Acc, Line) :-
    J = J_target, I > I_target, !,
    I_next is I - 1,
    generate_line(I_next, J, I_target, J_target, [{I, J}|Acc], Line).

% N x N-es mátrix váz létrehozása változókkal
mx(N, Mx) :-
    length(Mx, N),          
    create_rows(N, Mx).    

create_rows(_, []).
create_rows(N, [Row|Rest]) :-
    length(Row, N),         
    create_rows(N, Rest).

test_visszateker(N, InputList, OutputMatrix) :-
    mx(N, OutputMatrix),
    mx_roll(szt(N, 0, []), OutputMatrix, InputList).


%___________________________________________________________________________________________________________________________________________________________
%Mátrixbol adott oszlopot ad vissza
get_col([], _, []).
get_col([Row|Rows], C, [Val|Vals]) :-
    nth1(C, Row, Val),
    get_col(Rows, C, Vals).

%Mátrixbol adott sort ad vissza
get_row(Mx, R, Row) :-
    nth1(R, Mx, Row).

%Kooerdináták alapján ad vissza értéket
get_value(Mx, R, C, V) :-
    nth1(R, Mx, Row), 
    nth1(C, Row, V).

%Adott sorra változtatja mátrix R indexű sorát
replace_row(1,Row,[_|T],[Row|T]).
replace_row(Idx,Row,[H|T],[H|Tout]):-
    NewIdx is Idx-1,
    replace_row(NewIdx,Row,T,Tout).

%Adott oszlopra változtatja mátrix R indexű sorát
set_col([], _, [], []).
set_col([RowIn|RestIn], C, [E|RestCol], [RowOut|RestOut]) :-
    replace_list_with_element(C, RowIn, E, RowOut),
    set_col(RestIn, C, RestCol, RestOut).

set_row(MxI, R, NewRow, MxO) :-
    replace_list_with_element(R, MxI, NewRow, MxO).

replace_list_with_element(Idx, List, E, Out) :-
    Len is Idx - 1,
    length(H, Len),
    append(H, [_|T], List),
    append(H, [E|T], Out).

my_flatten([], []).
my_flatten([H|T], FlatList) :-
    is_list(H), !,
    append(H, FlatT, FlatList),
    my_flatten(T, FlatT).
my_flatten([H|T], [H|FlatT]) :-
    integer(H), !,
    my_flatten(T, FlatT).

flip_mx([], []).
flip_mx([[]|_], []).
flip_mx(Mx, [Col|T_Mx]) :-
    get_column_and_remainder(Mx, Col, Rem_Mx),
    flip_mx(Rem_Mx, T_Mx).

get_column_and_remainder([], [], []). 
get_column_and_remainder([[H|T]|Rest_Mx], [H|Rest_Col], [T|Rest_Rem]) :-
    get_column_and_remainder(Rest_Mx, Rest_Col, Rest_Rem).