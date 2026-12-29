"! The business said no. The text is for the person at the screen, the code
"! for a program that wants to react to one particular refusal.
CLASS zcx_erp DEFINITION PUBLIC INHERITING FROM cx_static_check FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    DATA mv_code TYPE string READ-ONLY.
    DATA mv_text TYPE string READ-ONLY.

    METHODS constructor
      IMPORTING iv_code TYPE csequence
                iv_text TYPE csequence.
    METHODS if_message~get_text REDEFINITION.
ENDCLASS.

CLASS zcx_erp IMPLEMENTATION.
  METHOD constructor.
    super->constructor( ).
    mv_code = iv_code.
    mv_text = iv_text.
  ENDMETHOD.

  METHOD if_message~get_text.
    result = mv_text.
  ENDMETHOD.
ENDCLASS.
