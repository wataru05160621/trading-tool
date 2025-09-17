//+------------------------------------------------------------------+
//|                                              TrapRepeatIfDone.mq5|
//|                                        MetaQuotes Software Corp. |
//|                                                                  |
//+------------------------------------------------------------------+
#property copyright "Copyright 2009-2017, MetaQuotes Software Corp."
#property link      "http://www.mql5.com"
#property version   "1.00"

#include <Trade\Trade.mqh>

input double MaximumRisk        = 0.02;    // Maximum Risk in percentage
input double DecreaseFactor     = 3;       // 最大連敗数
input int    MovingPeriod       = 12;      // Moving Average period
input int    MovingShift        = 6;       // Moving Average shift
input int		 trapCount				  = 50;      // トラップ数
input double		 lot						= 0.01				 //　lotサイズ
extern bool isBuyTrap = true;        			 //　注文フラグ
extern int profitPips = 100;          			// 利確幅
extern int trapIntervalPips = 50;    			 // トラップ間隔
extern double stoploss = 0;             		// 損切ライン

CTrade ExtTrade;

//--- 各マジックナンバーの割り当て
#define MA_MAGIC[100]
for (int i = 0 ; i <= trapCount ; i++)
	{
	MA_MAGIC[i] =  1234501 + i;
	}

	   TrapRate[1] = TrapBasicRate;
	   TrapRate[2] = TrapBasicRate - 1*TrapWidth_in_point*_Point;
	   TrapRate[3] = TrapBasicRate - 2*TrapWidth_in_point*_Point;
	   TrapRate[4] = TrapBasicRate - 3*TrapWidth_in_point*_Point;
	   TrapRate[5] = TrapBasicRate - 4*TrapWidth_in_point*_Point;
	   TrapRate[6] = TrapBasicRate - 5*TrapWidth_in_point*_Point;
	   TrapRate[7] = TrapBasicRate - 6*TrapWidth_in_point*_Point;


	void SetTrapBasicRate()
	{
		if( TrapMode_ == TRAP_BUY ) TrapBasicRate = SymbolInfoDouble(Symbol(),SYMBOL_ASK) + TrapWidth_in_point*_Point/2 +TrapWidth_in_point*_Point*3;
		else if( TrapMode_ == TRAP_SELL ) TrapBasicRate = SymbolInfoDouble(Symbol(),SYMBOL_BID) + TrapWidth_in_point*_Point/2 +TrapWidth_in_point*_Point*3;
	}

//+------------------------------------------------------------------+
//| Calculate optimal lot size                                       |
//+------------------------------------------------------------------+
double TradeSizeOptimized(void)
  {
   double price=0.0;
   double margin=0.0;
//--- ロットサイズを選択、銘柄が正しいか、ロットサイズが可能か、証拠金があるか
   if(!SymbolInfoDouble(_Symbol,SYMBOL_ASK,price))
      return(0.0);

//このEAをセットしているチャートの通貨ペアで
//price価格で1ロットのロングエントリーをする時に必要な証拠金を計算し、
//その金額を margin に代入する */
   if(!OrderCalcMargin(ORDER_TYPE_BUY,_Symbol,1.0,price,margin))
      return(0.0);
   if(margin<=0.0)
      return(0.0);

//--- ロットサイズを余剰証拠金*MaximumRisk/必要証拠金に設定
   double lot=NormalizeDouble(AccountInfoDouble(ACCOUNT_MARGIN_FREE)*MaximumRisk/margin,2);
//--- 取引終了していない損失注文の数を計算する
   if(DecreaseFactor>0)
     {
		 //--- 注文と取引の履歴を取得
      HistorySelect(0,TimeCurrent());
			//---約定履歴の数を取得
      int    orders=HistoryDealsTotal();  // total history deals
      int    losses=0;                    // number of losses orders without a break

			//約定履歴の数ループ
      for(int i=orders-1;i>=0;i--)
        {
				//約定履歴のIDを取得
         ulong ticket=HistoryDealGetTicket(i);
         if(ticket==0)
           {
            Print("HistoryDealGetTicket failed, no trade history");
            break;
           }
         //--- 違い銘柄ならcontinue
         if(HistoryDealGetString(ticket,DEAL_SYMBOL)!=_Symbol)
            continue;
         //--- このEAに設定されｔマジックナンバーをチェック
         if(HistoryDealGetInteger(ticket,DEAL_MAGIC)!=MA_MAGIC)
            continue;
         //--- そのときの利益をチェック
         double profit=HistoryDealGetDouble(ticket,DEAL_PROFIT);
         if(profit>0.0)
            break;
         if(profit<0.0)
            losses++;
        }
      //---連敗するごとにロットを下げる　（マイナス1/3）
      if(losses>1)
         lot=NormalizeDouble(lot-lot*losses/DecreaseFactor,1);
     }
//--- 最小ロットと計算したロットの比較
   double stepvol=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
   lot=stepvol*NormalizeDouble(lot/stepvol,0);

   double minvol=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
   if(lot<minvol)
      lot=minvol;
//--- 最大ロットと計算したロットの比較
   double maxvol=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX);
   if(lot>maxvol)
      lot=maxvol;
//--- トレードサイズを返す
   return(lot);
  }

	//+------------------------------------------------------------------+
	//| ロットサイズ固定の場合　　　　                                    |
	//+------------------------------------------------------------------+
int TradeSizeStatic(void)
{
	return(lot);
}

//+------------------------------------------------------------------+
//| Check for open position conditions                               |
//+------------------------------------------------------------------+
void CheckForOpen(void)
  {
   MqlRates rt[2];
//--- 正しくろうそく足の情報を取れていなければ関数を終了する
   if(CopyRates(_Symbol,_Period,0,2,rt)!=2)
     {
      Print("CopyRates of ",_Symbol," failed, no history");
      return;
     }
	//--- 切り替わったタイミング　以外は関数を終了
   if(rt[1].tick_volume>1)
      return;

//--- ＭＡの値を取得
   double   ma[1];
   if(CopyBuffer(ExtHandle,0,0,1,ma)!=1)
     {
      Print("CopyBuffer from iMA failed, no data");
      return;
     }
//--- 列挙型の変数signalを宣言、初期化
   ENUM_ORDER_TYPE signal=WRONG_VALUE;

	 //--- ろうそく足のオープンとクローズがmaを下抜けでショート
   if(rt[0].open>ma[0] && rt[0].close<ma[0])
      signal=ORDER_TYPE_SELL;    // sell conditions
   else
     {
		 //--- ろうそく足のオープンとクローズがmaを上抜けでロング
      if(rt[0].open<ma[0] && rt[0].close>ma[0])
         signal=ORDER_TYPE_BUY;  // buy conditions
     }
//--- シグナルが初期値であれば何もせず終了
   if(signal!=WRONG_VALUE)
     {
	//--- EAでの注文が許可されていて、ろうそく足が101本以上なら新規注文を発行
      if(TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) && Bars(_Symbol,_Period)>100)
         ExtTrade.PositionOpen(_Symbol,signal,TradeSizeOptimized(),
                               SymbolInfoDouble(_Symbol,signal==ORDER_TYPE_SELL ? SYMBOL_BID:SYMBOL_ASK),
                               0,0);
     }
//---
  }
//+------------------------------------------------------------------+
//| Check for close position conditions                              |
//+------------------------------------------------------------------+
void CheckForClose(void)
  {
   MqlRates rt[2];
//--- go trading only for first ticks of new bar
   if(CopyRates(_Symbol,_Period,0,2,rt)!=2)
     {
      Print("CopyRates of ",_Symbol," failed, no history");
      return;
     }
   if(rt[1].tick_volume>1)
      return;
//--- get current Moving Average
   double   ma[1];
   if(CopyBuffer(ExtHandle,0,0,1,ma)!=1)
     {
      Print("CopyBuffer from iMA failed, no data");
      return;
     }
//--- positions already selected before
   bool signal=false;
   long type=PositionGetInteger(POSITION_TYPE);

   if(type==(long)POSITION_TYPE_BUY && rt[0].open>ma[0] && rt[0].close<ma[0])
      signal=true;
   if(type==(long)POSITION_TYPE_SELL && rt[0].open<ma[0] && rt[0].close>ma[0])
      signal=true;
//--- additional checking
   if(signal)
     {
      if(TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) && Bars(_Symbol,_Period)>100)
         ExtTrade.PositionClose(_Symbol,3);
     }
//---
  }
//+------------------------------------------------------------------+
//| Position select depending on netting or hedging                  |
//+------------------------------------------------------------------+
bool SelectPosition()
  {
   bool res=false;
//--- check position in Hedging mode
   if(ExtHedging)
     {
      uint total=PositionsTotal();
      for(uint i=0; i<total; i++)
        {
         string position_symbol=PositionGetSymbol(i);
         if(_Symbol==position_symbol && MA_MAGIC==PositionGetInteger(POSITION_MAGIC))
           {
            res=true;
            break;
           }
        }
     }
//--- check position in Netting mode
   else
     {
      if(!PositionSelect(_Symbol))
         return(false);
      else
         return(PositionGetInteger(POSITION_MAGIC)==MA_MAGIC); //---check Magic number
     }
//--- result for Hedging mode
   return(res);
  }
//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit(void)
  {
//--- prepare trade class to control positions if hedging mode is active
   ExtHedging=((ENUM_ACCOUNT_MARGIN_MODE)AccountInfoInteger(ACCOUNT_MARGIN_MODE)==ACCOUNT_MARGIN_MODE_RETAIL_HEDGING);
   ExtTrade.SetExpertMagicNumber(MA_MAGIC);
   ExtTrade.SetMarginMode();
   ExtTrade.SetTypeFillingBySymbol(Symbol());
//--- Moving Average indicator
   ExtHandle=iMA(_Symbol,_Period,MovingPeriod,MovingShift,MODE_SMA,PRICE_CLOSE);
   if(ExtHandle==INVALID_HANDLE)
     {
      printf("Error creating MA indicator");
      return(INIT_FAILED);
     }
//--- ok
   return(INIT_SUCCEEDED);
  }
//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick(void)
  {
   if(SelectPosition())
      CheckForClose();
   else
      CheckForOpen();
  }
//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
  }
//+------------------------------------------------------------------+
