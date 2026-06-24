#include <avr/io.h>
#include <avr/interrupt.h>
#include <util/delay.h>
#include <string.h>

#define F_CPU 16000000UL
#define BAUD 9600
#define MYUBRR F_CPU/16/BAUD-1

volatile uint16_t update_interval = 1000;

void USART_Init(unsigned int ubrr)
{
    UBRRH = (unsigned char)(ubrr >> 8);
    UBRRL = (unsigned char)ubrr;
    UCSRB = (1 << RXEN) | (1 << TXEN) | (1 << RXCIE);
    UCSRC = (1 << URSEL) | (1 << UCSZ1) | (1 << UCSZ0);
}

void USART_Transmit(char data)
{
    while (!(UCSRA & (1 << UDRE)));
    UDR = data;
}

void USART_SendString(char* str) {
    for (uint8_t i = 0; i < strlen(str); i++) {
        USART_Transmit(str[i]);
    }
}

char USART_Receive() {
    while (!(UCSRA & (1 << RXC)));
    return UDR;
}

void processCommand(char* command) {
    if (strcmp(command, "1s") == 0) {
        update_interval = 1000;
    } else if (strcmp(command, "0.1s") == 0) {
        update_interval = 100;
    } else if (strcmp(command, "0.01s") == 0) {
        update_interval = 10;
    }
}

ISR(USART_RXC_vect)
{
    static char command[5];
    static uint8_t index = 0;
    
    char received = USART_Receive();
    if (received == '\n')
    {
        command[index] = '\0';
        processCommand(command);
        index = 0;
    }
    else if (index < sizeof(command) - 1)
    {
        command[index++] = received;
    }
}

void setup()
{
    USART_Init(MYUBRR);
    sei();
}

void loop()
{
    USART_SendString("Reading: 123\n");
    for (uint16_t i = 0; i < update_interval; i++)
    {
        _delay_ms(1); 
    }
    
}

int main(void)
{
    setup();
    while (1)
    {
        loop();
    }
}