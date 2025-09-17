//+------------------------------------------------------------------+
//|                                                TrapRepeatIFD.mq4 |
//|                                  Copyright (c) 2011, MT4-traripi |
//|                                        http://www.metaquotes.net |
//+------------------------------------------------------------------+
#property copyright "Copyright (c) 2011, MT4-traripi"
#property link      "http://mt4-traripi.seesaa.net"

#include <stderror.mqh>
#include <stdlib.mqh>

#define COMMENT "TrapRepeatIFD"
#define WAIT_TIME 5

// ?g???b?v?Q1?p
extern double lots = 0.01;            // ???b?g??
extern double maxOpenPrice = 90.00;  // ?V?K?w?l?i????l?j
extern int trapCount = 30;            // ?g???b?v??
extern int profitPips = 100;          // ???v??
extern int trapIntervalPips = 50;     // ?g???b?v??
extern double stoploss = 0;             // ?X?g?b?v???X
extern bool isBuyTrap = true;        // ??/??
extern int magic = 1000;              // MAGIC NUMBER

extern bool isTrendFollowOnly = false;
extern int stopOrderSpreadPips = 5;
extern int doOrderRangePips = 300;

int slippage = 3;

// ???????????F
color ArrowColor[6] = {Green, Red, Green, Red, Green, Red};
double pointPerPips;
int slippagePips;

int ticketArray[];
int magicArray[];

//+------------------------------------------------------------------+
//| expert initialization function                                   |
//+------------------------------------------------------------------+
int init() {
    // 5digit???????
    int mult = 1;
    if(Digits == 3 || Digits == 5) {
        mult = 10;
    }
    pointPerPips = Point * mult;
    slippagePips = slippage * mult;
    
    return(0);
}

//+------------------------------------------------------------------+
//| expert deinitialization function                                 |
//+------------------------------------------------------------------+
int deinit() {
    return(0);
}


//+------------------------------------------------------------------+
//| expert start function                                            |
//+------------------------------------------------------------------+
int start(){

    // ?g???[?h??~????????????
    if(IsTradeAllowed() == false) {
        Print("Trade not Allowed");
        return(0);
    }

    if(initOrderTicketInfo() == false) return(0);

    doTrapRepeatIfDone(isBuyTrap, lots, maxOpenPrice
                       , trapCount , profitPips, trapIntervalPips
                       , stoploss, magic);
    
    return(0);
}
//+------------------------------------------------------------------+

// ?g?????s?????s????
int doTrapRepeatIfDone(bool isBuyTrap, double lots, double maxOpenPrice, int trapCount, int profitPips, int trapIntervalPips, double stoploss, int magic) {

    for(int i=0; i < trapCount; i++){
    
        double openPrice = maxOpenPrice - trapIntervalPips * i * pointPerPips;

        // ???l????????????????????o?????
        double currentPrice;
        if(isBuyTrap){
            currentPrice = Ask;
        } else {
            currentPrice = Bid;
        }
        if( doOrderRangePips != 0 &&
             (openPrice < currentPrice - doOrderRangePips * pointPerPips || openPrice > currentPrice + doOrderRangePips * pointPerPips) ){
            continue;
        }

        double closePrice;
        if(isBuyTrap == true){
            closePrice = openPrice + profitPips * pointPerPips;  
        } else {
            closePrice = openPrice - profitPips * pointPerPips;  
        }
    
        int magicNumber = magic+i;

        // ?????????`?F?b?N???A??????????????s?[?g????
        int ticket = getOrderTicket(magicNumber);
        if ( ticket <= 0) {
            ticket = doRepeatIfDone(lots, openPrice, slippagePips, stoploss, closePrice, isBuyTrap, magicNumber);
        }
    
    }

}

// ?w????????????s?[?gIfDone?????????s????
int doRepeatIfDone(double lots, double openPrice, int slippage, double stoploss, double closePrice, bool isBuyTrap, int magic) {


    // ?????`??????????
    int tradeType = -1;

    if( isTrendFollowOnly == true ) {
        // ?g?????h?t?H???[???[?h????A?g?????h?t?H???[???m?F??????A
        // ASK?l????U?A?l??????l??B?????????l????????????????
        // ???s?[?g??????????
        if(isBuyTrap && openPrice >= Ask + stopOrderSpreadPips * pointPerPips ) {
            tradeType = OP_BUYSTOP;
        } else if(!isBuyTrap && openPrice < Bid - stopOrderSpreadPips * pointPerPips ) {
            tradeType = OP_SELLSTOP;
        }
    } else {
        if(isBuyTrap && openPrice <= Ask) {
            // ??????????A???l <= ??????i?iAsk) ?????????w?l
            tradeType = OP_BUYLIMIT;
        } else if(isBuyTrap && openPrice > Ask) {
            // ??????????A???l > ??????i?iAsk) ?????????t?w?l
            tradeType = OP_BUYSTOP;
        } else if(!isBuyTrap && openPrice >= Bid) {
            // ????????A???l >= ??????i?iBid) ????????w?l
            tradeType = OP_SELLLIMIT;
        } else if(!isBuyTrap && openPrice < Bid) {
            // ????????A???l < ??????i?iBid) ????????t?w?l
            tradeType = OP_SELLSTOP;
        }
    }
    
    // ?????`?????????s?v??????????I??????
    if(tradeType == -1) {
        return(-1);
    }
    
    int errCode = 0;
    int ticket = doOrderSend(tradeType,lots,openPrice,slippage,stoploss,closePrice,COMMENT,magic,errCode);

    return(ticket);

}

// ????????
int doOrderSend(int type, double lots, double openPrice, int slippage, double stoploss, double closePrice, string comment, int magic, int &errCode) {

    openPrice = NormalizeDouble(openPrice, Digits);
    stoploss = NormalizeDouble(stoploss, Digits);
    closePrice = NormalizeDouble(closePrice, Digits);

    int starttime = GetTickCount();

    while(true) {

        if(GetTickCount() - starttime > WAIT_TIME * 1000) {
            Print("OrderSend timeout. Check the experts log.");
            return(false);
        }

        if(IsTradeAllowed() == true) {
            RefreshRates();
            int ticket = OrderSend(Symbol(), type, lots, openPrice, slippage, stoploss, closePrice, comment, magic, 0, ArrowColor[type]);
            if( ticket > 0) {
                return(ticket);
            }

            errCode = GetLastError();
            Print("[OrderSendError] : ", errCode, " ", ErrorDescription(errCode));
            Print("price=",openPrice,": stop=",stoploss,": close=",closePrice);
            if(errCode == ERR_INVALID_PRICE || errCode == ERR_INVALID_STOPS) {
                break;
            }
        }
        Sleep(100);
    }
    return(-1);
}


bool initOrderTicketInfo(){

    // ?????y?A????????èÔ
    int orderCount=0;
    for(int j=0; j < OrdersTotal(); j++) { 
        if(OrderSelect(j,SELECT_BY_POS,MODE_TRADES) == false) return(false);
        if(OrderSymbol() == Symbol()) {
            orderCount++;
        }
    }
    
    // ?z?????????
    ArrayResize(ticketArray,orderCount);
    ArrayResize(magicArray,orderCount);
    orderCount=0;

    // ?z???Z?b?g
    for(j=0; j < OrdersTotal(); j++) { 
        if(OrderSelect(j,SELECT_BY_POS,MODE_TRADES) == false) return(false);
        if(OrderSymbol() == Symbol()) {
            ticketArray[orderCount] = OrderTicket();
            magicArray[orderCount] = OrderMagicNumber();
            orderCount++;
        }
    }
    
    return(true);
    
}


// ?w????MAGIC??????????????????`?F?b?N????
//
int getOrderTicket(int magic){

    int orderCount = 0;
    int ticket = -1;
    for(int i=0; i < ArraySize(magicArray); i++) { 
        if(magic == magicArray[i]) {
            ticket = ticketArray[i];
            orderCount++;
        }
    }

    if(orderCount > 1){
        Print("order duplicate:MagicNumber=",magic,", orderCount=",orderCount);
    }
    
    return(ticket);
} 
