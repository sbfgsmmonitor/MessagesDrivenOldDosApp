typedef unsigned int word;
typedef unsigned char byte;
typedef byte boolean;
#define false 0
#define true  1
typedef char far * pointer;
typedef char string;
/* typedef void pascal far procedure; */

#define  MS_ESC      1
#define  MS_KEY      2
#define  MS_FNC      3
#define  MS_MOV      4
#define  MS_L1MOUS   5
#define  MS_L2MOUS   6
#define  MS_R1MOUS   7
#define  MS_R2MOUS   8
#define  MN_LOOP     9
#define  MN_QUIT     10
#define  BX_QUIT     11
#define  MN_USER     511
#define  BX_USER     1023

#define  BX_DBL      true
#define  BX_CLS      true
#define  BX_DFT      false
#define  ESC         27
#define  ARROW_UP    72
#define  ARROW_DOWN  80
#define  ARROW_LEFT  75
#define  ARROW_RIGHT 77
#define  HOME        71
#define  KEY_END     79
#define  PAGE_UP     73
#define  PAGE_DOWN   81
#define  SUPP        83
#define  BCKSP       8
#define  CRLF        13
#define  BELL        07
#define  TAB         9
#define  sTAB        15
#define  PF          127
#define  KEY_PF      59
#define  SHIFT_PF    84
#define  CTL_PF      94
#define  ALT_PF      104
#define  NO_DATA     (pointer) 0

#define right_button 0x02
#define left_button  0x01
#define no_button    0xff

#define NIL (pointer) 0

enum typ_move {no_mov,mov_cr,mov_up,mov_down,mov_left,mov_right,mov_begin,
               mov_end,mov_page_up,mov_page_down,mov_supp,mov_tab,mov_stab};
struct t_str_sta {
    string msg_st[80];
    struct t_str_sta far *prev_st;
  };
typedef struct t_str_sta far * p_str_sta;
struct t_vid_item {
    char asc_val;
    byte att_val;
  };
struct t_sav_box {
    struct t_sav_inf {
        byte col1,lin1,col2,lin2;
        byte cur_x,cur_y;
        struct t_sav_box far *prev_box;
      } sav_inf;
    struct t_vid_item sav_box[1999];
  };
typedef struct t_sav_box far * p_sav_box;
struct t_stack_proc {
    void pascal far (*fproc)(pointer,word);
    pointer fdata;
    struct t_stack_proc far *prev_proc;
  };
typedef struct t_stack_proc far * p_stack_proc;
struct t_list_msg {
    word nmsg;
    struct t_stack_proc far *last_proc;
    struct t_list_msg far *next_msg;
  };
typedef struct t_list_msg far * p_list_msg;
struct t_list_send {
    word nmsg;
    struct t_list_send far *next_send;
  };
typedef struct t_list_send far * p_list_send;
struct t_list_man {
    struct t_list_send far *first_send;
    struct t_list_send far *last_send;
  };
typedef struct t_list_man far * p_list_man;
struct t_env_msg_man {
    struct t_list_msg far *first_msg;
    struct t_list_man list_man;
    struct t_list_send far *first_wait;
    struct t_env_msg_man far *prev_env;
  };
typedef struct t_env_msg_man far * p_env_msg_man;

extern p_str_sta last_st;
extern p_sav_box last_box;
extern byte ctl_fnc;
extern unsigned char sys_key;
extern byte mov_exit;
extern p_env_msg_man last_msg_man;
extern struct {
           byte col,lin;
           boolean mouse_disabled;
         } click_mouse;
extern struct {
    boolean mouse_found,text_mouse,mouse_on,mouse_off;
    boolean double_click;
    byte click_delay; /* en 10‚me de seconde : 0 pas de d‚lais */
  } mouse_man;

/* Unit CRT */
extern byte textattr;
extern boolean checksnow;

/* Unit DBRUN (messages de d‚boguage) */
extern char far *sh,*kp,*mb,*av,*ap,*rs;

/* Unit DBMOUSE */
extern void far hide_mouse(void);
extern void far show_mouse(void);
extern byte pascal far get_double_click(void);
extern byte pascal far get_new_mouse_column(void);
extern byte pascal far get_new_mouse_line(void);
extern byte pascal far get_new_pressed(void);

/* Unit DBRUN (Interface) */
extern void pascal far save_box(byte,byte,byte,byte);
extern void pascal far restore_box(void);
extern void pascal far disable_mouse(void);
extern void pascal far enable_mouse(void);
extern boolean pascal far is_mouse_enabled(void);
extern void pascal far write_zstr(char far *);
extern void pascal far writeln_zstr(char far *);
extern void pascal far write_str(char far *);
extern void pascal far writeln_str(char far *);
extern void pascal far write_char(char);
extern void pascal far mem_move(pointer,pointer,word);

/* Unit CRT */
extern byte pascal far wherex(void);
extern byte pascal far wherey(void);
extern void pascal far gotoxy(byte,byte);
extern char pascal far readkey(void);
extern boolean pascal far keypressed(void);
extern void pascal far delay(word);

