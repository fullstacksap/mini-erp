"! Reads the ledger. Balances are added up from the journal every time and
"! stored nowhere, so they cannot drift away from it.
CLASS zcl_erp_ledger DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_balance,
             saknr  TYPE zska1-saknr,
             txt50  TYPE zska1-txt50,
             ktoks  TYPE zska1-ktoks,
             debit  TYPE zbseg-dmbtr,
             credit TYPE zbseg-dmbtr,
           END OF ty_balance.
    TYPES ty_balances TYPE STANDARD TABLE OF ty_balance WITH DEFAULT KEY.

    "! One line per account. The balance stands on one side only: an account
    "! with 5 debit and 3 credit shows 2 debit.
    CLASS-METHODS trial_balance
      RETURNING VALUE(rt_balances) TYPE ty_balances.

    "! Debit minus credit.
    CLASS-METHODS balance_of
      IMPORTING iv_saknr          TYPE zska1-saknr
      RETURNING VALUE(rv_balance) TYPE zbseg-dmbtr.
ENDCLASS.

CLASS zcl_erp_ledger IMPLEMENTATION.
  METHOD trial_balance.
    DATA lt_accounts TYPE STANDARD TABLE OF zska1 WITH DEFAULT KEY.
    DATA ls_account  TYPE zska1.
    DATA ls_balance  TYPE ty_balance.
    DATA lv_net      TYPE zbseg-dmbtr.

    SELECT * FROM zska1 INTO TABLE lt_accounts
      WHERE mandt = sy-mandt ORDER BY saknr.
    LOOP AT lt_accounts INTO ls_account.
      CLEAR ls_balance.
      MOVE-CORRESPONDING ls_account TO ls_balance.
      lv_net = balance_of( ls_account-saknr ).
      IF lv_net >= 0.
        ls_balance-debit = lv_net.
      ELSE.
        ls_balance-credit = 0 - lv_net.
      ENDIF.
      APPEND ls_balance TO rt_balances.
    ENDLOOP.
  ENDMETHOD.

  METHOD balance_of.
    DATA lt_items TYPE STANDARD TABLE OF zbseg WITH DEFAULT KEY.
    DATA ls_item  TYPE zbseg.

    SELECT * FROM zbseg INTO TABLE lt_items
      WHERE mandt = sy-mandt AND saknr = iv_saknr.
    LOOP AT lt_items INTO ls_item.
      IF ls_item-shkzg = zcl_erp_journal=>c_side-debit.
        rv_balance = rv_balance + ls_item-dmbtr.
      ELSE.
        rv_balance = rv_balance - ls_item-dmbtr.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
